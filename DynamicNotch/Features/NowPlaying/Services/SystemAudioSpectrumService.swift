import CoreAudio
import CoreGraphics
import Foundation
import os

/// Captures system output audio via a Core Audio Process Tap (macOS 14.2+)
/// and streams 6-band FFT spectrum levels to active UI consumers.
final class SystemAudioSpectrumService: AudioSpectrumProviding {
    private static let ringCapacity = 4096
    private static let normalIntervalNanoseconds: UInt64 = 16_666_667      // ~60 Hz
    private static let lowPowerIntervalNanoseconds: UInt64 = 33_333_333    // ~30 Hz
    private static let captureAccessState = OSAllocatedUnfairLock(initialState: false)

    static var hasConfirmedCaptureAccess: Bool {
        captureAccessState.withLock { $0 }
    }

    @discardableResult
    static func probeCaptureAccess() -> Bool {
        guard #available(macOS 14.2, *) else { return false }

        let tapDescription = CATapDescription(stereoGlobalTapButExcludeProcesses: [])
        tapDescription.uuid = UUID()
        tapDescription.name = "DynamicNotch Audio Access Probe"
        tapDescription.isPrivate = true
        tapDescription.muteBehavior = .unmuted

        var probeTapID: AudioObjectID = kAudioObjectUnknown
        let status = AudioHardwareCreateProcessTap(tapDescription, &probeTapID)
        let granted = status == noErr && probeTapID != kAudioObjectUnknown
        if probeTapID != kAudioObjectUnknown {
            AudioHardwareDestroyProcessTap(probeTapID)
        }
        captureAccessState.withLock { $0 = granted }
        return granted
    }

    private final class AudioRingBuffer {
        private var lock = os_unfair_lock()
        private let buffer: UnsafeMutableBufferPointer<Float>
        private var writeIndex = 0
        private var validCount = 0
        let capacity: Int

        init(capacity: Int) {
            self.capacity = capacity
            let ptr = UnsafeMutablePointer<Float>.allocate(capacity: capacity)
            ptr.initialize(repeating: 0, count: capacity)
            self.buffer = UnsafeMutableBufferPointer(start: ptr, count: capacity)
        }

        deinit {
            buffer.baseAddress?.deinitialize(count: capacity)
            buffer.baseAddress?.deallocate()
        }

        /// Non-blocking write intended for the Core Audio realtime IOProc thread.
        func tryWriteMonoSamples(from bufferList: UnsafeMutableAudioBufferListPointer, isNonInterleaved: Bool) {
            guard os_unfair_lock_trylock(&lock) else { return }
            defer { os_unfair_lock_unlock(&lock) }

            guard !bufferList.isEmpty else { return }

            if isNonInterleaved {
                let channelCount = bufferList.count
                guard channelCount > 0,
                      let firstData = bufferList[0].mData else { return }
                let frameCount = Int(bufferList[0].mDataByteSize) / MemoryLayout<Float>.size
                guard frameCount > 0 else { return }

                let invChannels = 1.0 / Float(channelCount)
                if channelCount == 1 {
                    let ch0 = firstData.assumingMemoryBound(to: Float.self)
                    for frame in 0..<frameCount {
                        writeSampleUnlocked(ch0[frame])
                    }
                } else {
                    for frame in 0..<frameCount {
                        var sum: Float = 0
                        for ch in 0..<channelCount {
                            if let data = bufferList[ch].mData {
                                let ptr = data.assumingMemoryBound(to: Float.self)
                                sum += ptr[frame]
                            }
                        }
                        writeSampleUnlocked(sum * invChannels)
                    }
                }
            } else {
                guard let firstData = bufferList[0].mData else { return }
                let channelCount = max(1, Int(bufferList[0].mNumberChannels))
                let totalFloats = Int(bufferList[0].mDataByteSize) / MemoryLayout<Float>.size
                let frameCount = totalFloats / channelCount
                guard frameCount > 0 else { return }

                let ptr = firstData.assumingMemoryBound(to: Float.self)
                let invChannels = 1.0 / Float(channelCount)

                if channelCount == 1 {
                    for frame in 0..<frameCount {
                        writeSampleUnlocked(ptr[frame])
                    }
                } else {
                    for frame in 0..<frameCount {
                        var sum: Float = 0
                        let base = frame * channelCount
                        for ch in 0..<channelCount {
                            sum += ptr[base + ch]
                        }
                        writeSampleUnlocked(sum * invChannels)
                    }
                }
            }
        }

        func readLatest(into destination: inout [Float]) -> Bool {
            os_unfair_lock_lock(&lock)
            defer { os_unfair_lock_unlock(&lock) }

            let count = destination.count
            guard validCount >= count else { return false }

            let startIndex = (writeIndex - count + capacity) % capacity
            if startIndex + count <= capacity {
                for i in 0..<count {
                    destination[i] = buffer[startIndex + i]
                }
            } else {
                let firstPart = capacity - startIndex
                for i in 0..<firstPart {
                    destination[i] = buffer[startIndex + i]
                }
                for i in 0..<(count - firstPart) {
                    destination[firstPart + i] = buffer[i]
                }
            }
            return true
        }

        func reset() {
            os_unfair_lock_lock(&lock)
            defer { os_unfair_lock_unlock(&lock) }
            buffer.initialize(repeating: 0)
            writeIndex = 0
            validCount = 0
        }

        @inline(__always)
        private func writeSampleUnlocked(_ sample: Float) {
            buffer[writeIndex] = sample
            writeIndex = (writeIndex + 1) % capacity
            if validCount < capacity {
                validCount += 1
            }
        }
    }

    @MainActor
    private var consumers: [UUID: @MainActor (AudioSpectrumUpdate) -> Void] = [:]

    private let processingQueue = DispatchQueue(
        label: "com.dynamicnotch.audio-spectrum",
        qos: .userInteractive
    )
    private let ringBuffer = AudioRingBuffer(capacity: ringCapacity)
    private let analyzer = AudioSpectrumAnalyzer()
    private var sampleScratch = [Float](repeating: 0, count: AudioSpectrumAnalyzer.defaultFFTSize)

    private var tapID: AudioObjectID = kAudioObjectUnknown
    private var aggregateDeviceID: AudioDeviceID = kAudioObjectUnknown
    private var ioProcID: AudioDeviceIOProcID?
    private var sampleRate: Double = 48_000
    private var analysisTimer: DispatchSourceTimer?
    private var isCapturing = false
    private var activeConsumerCount = 0

    deinit {
        let tap = tapID
        let device = aggregateDeviceID
        let ioProc = ioProcID
        let timer = analysisTimer
        timer?.cancel()
        if let ioProc, device != kAudioObjectUnknown {
            AudioDeviceStop(device, ioProc)
            AudioDeviceDestroyIOProcID(device, ioProc)
        }
        if device != kAudioObjectUnknown {
            AudioHardwareDestroyAggregateDevice(device)
        }
        if tap != kAudioObjectUnknown {
            if #available(macOS 14.2, *) {
                AudioHardwareDestroyProcessTap(tap)
            }
        }
    }

    @MainActor
    func addConsumer(_ id: UUID, handler: @escaping @MainActor (AudioSpectrumUpdate) -> Void) {
        let isNewConsumer = consumers[id] == nil
        consumers[id] = handler

        if isNewConsumer {
            processingQueue.async { [weak self] in
                guard let self else { return }
                self.activeConsumerCount += 1
                self.startCaptureIfNeeded()
            }
        }
    }

    @MainActor
    func removeConsumer(_ id: UUID) {
        guard consumers.removeValue(forKey: id) != nil else { return }

        processingQueue.async { [weak self] in
            guard let self else { return }
            self.activeConsumerCount = max(0, self.activeConsumerCount - 1)
            if self.activeConsumerCount == 0 {
                self.stopCapture()
            }
        }
    }

    private func startCaptureIfNeeded() {
        guard activeConsumerCount > 0, !isCapturing else { return }

        guard #available(macOS 14.2, *) else {
            notifyConsumers(.unavailable)
            return
        }

        let tapDescription = CATapDescription(stereoGlobalTapButExcludeProcesses: [])
        let tapUUID = UUID()
        tapDescription.uuid = tapUUID
        tapDescription.name = "DynamicNotch Audio Visualizer Tap"
        tapDescription.isPrivate = true
        tapDescription.muteBehavior = .unmuted

        var createdTapID: AudioObjectID = kAudioObjectUnknown
        let tapStatus = AudioHardwareCreateProcessTap(tapDescription, &createdTapID)
        guard tapStatus == noErr, createdTapID != kAudioObjectUnknown else {
            notifyConsumers(.unavailable)
            return
        }
        tapID = createdTapID

        var streamFormat = AudioStreamBasicDescription()
        var formatSize = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        var formatAddress = AudioObjectPropertyAddress(
            mSelector: kAudioTapPropertyFormat,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let formatStatus = AudioObjectGetPropertyData(
            createdTapID,
            &formatAddress,
            0,
            nil,
            &formatSize,
            &streamFormat
        )
        if formatStatus == noErr, streamFormat.mSampleRate > 0 {
            sampleRate = streamFormat.mSampleRate
        } else {
            sampleRate = 48_000
        }
        let isNonInterleaved = (streamFormat.mFormatFlags & kAudioFormatFlagIsNonInterleaved) != 0

        let aggregateUID = "com.dynamicnotch.audio-spectrum.\(UUID().uuidString)"
        let aggregateDescription: [String: Any] = [
            kAudioAggregateDeviceNameKey: "DynamicNotch Audio Visualizer",
            kAudioAggregateDeviceUIDKey: aggregateUID,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceTapListKey: [
                [
                    kAudioSubTapUIDKey: tapUUID.uuidString,
                    kAudioSubTapDriftCompensationKey: true
                ]
            ]
        ]

        var createdDeviceID: AudioDeviceID = kAudioObjectUnknown
        let aggregateStatus = AudioHardwareCreateAggregateDevice(
            aggregateDescription as CFDictionary,
            &createdDeviceID
        )
        guard aggregateStatus == noErr, createdDeviceID != kAudioObjectUnknown else {
            stopCapture()
            notifyConsumers(.unavailable)
            return
        }
        aggregateDeviceID = createdDeviceID

        let ring = ringBuffer
        var createdIOProcID: AudioDeviceIOProcID?
        let ioProcStatus = AudioDeviceCreateIOProcIDWithBlock(
            &createdIOProcID,
            createdDeviceID,
            nil
        ) { _, inInputData, _, _, _ in
            let bufferList = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: inInputData))
            ring.tryWriteMonoSamples(from: bufferList, isNonInterleaved: isNonInterleaved)
        }
        guard ioProcStatus == noErr, let createdIOProcID else {
            stopCapture()
            notifyConsumers(.unavailable)
            return
        }
        ioProcID = createdIOProcID

        let startStatus = AudioDeviceStart(createdDeviceID, createdIOProcID)
        guard startStatus == noErr else {
            stopCapture()
            notifyConsumers(.unavailable)
            return
        }

        ringBuffer.reset()
        analyzer.reset()
        isCapturing = true
        Self.captureAccessState.withLock { $0 = true }
        startAnalysisTimer()
    }

    private func stopCapture() {
        analysisTimer?.cancel()
        analysisTimer = nil

        if let ioProc = ioProcID, aggregateDeviceID != kAudioObjectUnknown {
            AudioDeviceStop(aggregateDeviceID, ioProc)
            AudioDeviceDestroyIOProcID(aggregateDeviceID, ioProc)
        }
        ioProcID = nil

        if aggregateDeviceID != kAudioObjectUnknown {
            AudioHardwareDestroyAggregateDevice(aggregateDeviceID)
        }
        aggregateDeviceID = kAudioObjectUnknown

        if tapID != kAudioObjectUnknown {
            if #available(macOS 14.2, *) {
                AudioHardwareDestroyProcessTap(tapID)
            }
        }
        tapID = kAudioObjectUnknown

        ringBuffer.reset()
        analyzer.reset()
        isCapturing = false
    }

    private func startAnalysisTimer() {
        analysisTimer?.cancel()

        let timer = DispatchSource.makeTimerSource(queue: processingQueue)
        let interval = ProcessInfo.processInfo.isLowPowerModeEnabled
            ? Self.lowPowerIntervalNanoseconds
            : Self.normalIntervalNanoseconds
        timer.schedule(
            deadline: .now() + .nanoseconds(Int(interval)),
            repeating: .nanoseconds(Int(interval)),
            leeway: .milliseconds(4)
        )
        timer.setEventHandler { [weak self] in
            self?.processTick()
        }
        analysisTimer = timer
        timer.resume()
    }

    private func processTick() {
        guard isCapturing else { return }

        let levels: [CGFloat]
        if ringBuffer.readLatest(into: &sampleScratch) {
            levels = analyzer.process(samples: sampleScratch, sampleRate: sampleRate)
        } else {
            levels = [CGFloat](repeating: 0, count: analyzer.bandCount)
        }
        notifyConsumers(.levels(levels))
    }

    private func notifyConsumers(_ update: AudioSpectrumUpdate) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            for handler in self.consumers.values {
                handler(update)
            }
        }
    }
}
