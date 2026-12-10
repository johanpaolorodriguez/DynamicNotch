import Accelerate
import CoreGraphics
import Foundation

/// Converts time-domain mono Float32 PCM samples into normalized perceptual frequency bands.
final class AudioSpectrumAnalyzer {
    static let defaultBandCount = 6
    static let defaultFFTSize = 1024

    private static let bandEdgesHz: [Float] = [60, 150, 350, 800, 2_000, 5_000, 12_000]
    private static let perceptualTiltDB: [Float] = [0, 2, 4, 6, 8, 10]

    let fftSize: Int
    let bandCount: Int

    private let log2n: vDSP_Length
    private let fftSetup: vDSP.FFT<DSPSplitComplex>
    private let hannWindow: [Float]

    private var windowed: [Float]
    private var realPart: [Float]
    private var imagPart: [Float]
    private var magnitudes: [Float]
    private var smoothedLevels: [Float]

    private let noiseFloorDB: Float = -64
    private let baseCeilingDB: Float = -10
    private let minAdaptiveCeilingDB: Float = -34
    private let attackAlpha: Float = 0.58
    private let decayAlpha: Float = 0.22
    private var adaptiveCeilingDB: Float = -14

    init(fftSize: Int = AudioSpectrumAnalyzer.defaultFFTSize, bandCount: Int = AudioSpectrumAnalyzer.defaultBandCount) {
        let clampedFFT = max(256, fftSize)
        let log2Value = vDSP_Length(round(log2(Double(clampedFFT))))
        let powerOfTwoSize = 1 << Int(log2Value)

        self.fftSize = powerOfTwoSize
        self.bandCount = max(1, bandCount)
        self.log2n = log2Value

        guard let setup = vDSP.FFT(log2n: log2Value, radix: .radix2, ofType: DSPSplitComplex.self) else {
            fatalError("Failed to create vDSP FFT setup for size \(powerOfTwoSize)")
        }
        self.fftSetup = setup
        self.hannWindow = vDSP.window(
            ofType: Float.self,
            usingSequence: .hanningDenormalized,
            count: powerOfTwoSize,
            isHalfWindow: false
        )
        self.windowed = [Float](repeating: 0, count: powerOfTwoSize)
        self.realPart = [Float](repeating: 0, count: powerOfTwoSize / 2)
        self.imagPart = [Float](repeating: 0, count: powerOfTwoSize / 2)
        self.magnitudes = [Float](repeating: 0, count: powerOfTwoSize / 2)
        self.smoothedLevels = [Float](repeating: 0, count: self.bandCount)
    }

    func reset() {
        for i in 0..<smoothedLevels.count {
            smoothedLevels[i] = 0
        }
        adaptiveCeilingDB = -14
    }

    /// Processes a frame of mono Float32 samples (must have at least `fftSize` samples)
    /// and returns `bandCount` normalized values in `0...1`.
    func process(samples: [Float], sampleRate: Double) -> [CGFloat] {
        guard samples.count >= fftSize else {
            return decayTowardZero()
        }

        let resolvedSampleRate = sampleRate > 0 ? Float(sampleRate) : 48_000

        // Copy latest fftSize samples and apply Hann window.
        let startOffset = samples.count - fftSize
        samples.withUnsafeBufferPointer { src in
            guard let base = src.baseAddress else { return }
            vDSP_vmul(base.advanced(by: startOffset), 1, hannWindow, 1, &windowed, 1, vDSP_Length(fftSize))
        }

        let halfCount = fftSize / 2

        realPart.withUnsafeMutableBufferPointer { realBuf in
            imagPart.withUnsafeMutableBufferPointer { imagBuf in
                guard let realBase = realBuf.baseAddress, let imagBase = imagBuf.baseAddress else { return }
                var split = DSPSplitComplex(realp: realBase, imagp: imagBase)

                windowed.withUnsafeBufferPointer { winBuf in
                    winBuf.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: halfCount) { complexPtr in
                        vDSP_ctoz(complexPtr, 2, &split, 1, vDSP_Length(halfCount))
                    }
                }

                fftSetup.forward(input: split, output: &split)

                // Zero DC component so any DC offset doesn't pollute low-frequency bands.
                realBase[0] = 0
                imagBase[0] = 0

                magnitudes.withUnsafeMutableBufferPointer { magBuf in
                    guard let magBase = magBuf.baseAddress else { return }
                    vDSP_zvmags(&split, 1, magBase, 1, vDSP_Length(halfCount))
                }
            }
        }

        // Convert squared magnitudes to linear amplitude scaled by FFT size and Hann coherent gain.
        var count32 = Int32(halfCount)
        vvsqrtf(&magnitudes, magnitudes, &count32)
        // vDSP real FFT scales by 2; Hann coherent gain is 0.5 -> divide by fftSize / 2.
        var normFactor = 1.0 / Float(halfCount)
        vDSP_vsmul(magnitudes, 1, &normFactor, &magnitudes, 1, vDSP_Length(halfCount))

        let binWidth = resolvedSampleRate / Float(fftSize)
        var rawBandDB = [Float](repeating: noiseFloorDB, count: bandCount)
        var framePeakDB: Float = noiseFloorDB

        for band in 0..<bandCount {
            let (lowHz, highHz) = frequencyRange(forBand: band)
            let startBin = max(1, min(halfCount - 1, Int(floor(lowHz / binWidth))))
            let endBin = max(startBin, min(halfCount - 1, Int(ceil(highHz / binWidth))))

            var sumSquares: Float = 0
            var peakMag: Float = 0
            let binCount = endBin - startBin + 1

            for bin in startBin...endBin {
                let mag = magnitudes[bin]
                sumSquares += mag * mag
                if mag > peakMag {
                    peakMag = mag
                }
            }

            let rms = sqrt(sumSquares / Float(max(1, binCount)))
            // Blend RMS and peak so both sustained chords and sharp transients register clearly.
            let combinedMag = rms * 0.65 + peakMag * 0.35
            let tilt = band < Self.perceptualTiltDB.count ? Self.perceptualTiltDB[band] : 0
            let db = 20 * log10(max(combinedMag, 1e-7)) + tilt

            rawBandDB[band] = db
            if db > framePeakDB {
                framePeakDB = db
            }
        }

        // Slowly adapt ceiling so quieter songs still animate well while silence drops to 0.
        if framePeakDB > adaptiveCeilingDB {
            adaptiveCeilingDB = adaptiveCeilingDB * 0.7 + framePeakDB * 0.3
        } else if framePeakDB > noiseFloorDB + 6 {
            adaptiveCeilingDB = max(minAdaptiveCeilingDB, adaptiveCeilingDB - 0.12)
        }
        let effectiveCeilingDB = min(baseCeilingDB, max(minAdaptiveCeilingDB, adaptiveCeilingDB))
        let dynamicRange = max(12, effectiveCeilingDB - noiseFloorDB)

        var output = [CGFloat](repeating: 0, count: bandCount)
        for band in 0..<bandCount {
            let db = rawBandDB[band]
            let normalized: Float
            if db <= noiseFloorDB {
                normalized = 0
            } else {
                let linear = (db - noiseFloorDB) / dynamicRange
                let clamped = min(max(linear, 0), 1)
                // Slight perceptual curve for punchier visual dynamics.
                normalized = pow(clamped, 1.15)
            }

            let previous = smoothedLevels[band]
            let alpha = normalized >= previous ? attackAlpha : decayAlpha
            let smoothed = previous + alpha * (normalized - previous)
            smoothedLevels[band] = smoothed < 0.005 ? 0 : smoothed
            output[band] = CGFloat(smoothedLevels[band])
        }

        return output
    }

    private func decayTowardZero() -> [CGFloat] {
        var output = [CGFloat](repeating: 0, count: bandCount)
        for i in 0..<bandCount {
            let decayed = smoothedLevels[i] * (1 - decayAlpha)
            smoothedLevels[i] = decayed < 0.005 ? 0 : decayed
            output[i] = CGFloat(smoothedLevels[i])
        }
        return output
    }

    private func frequencyRange(forBand band: Int) -> (Float, Float) {
        if bandCount == Self.bandEdgesHz.count - 1 {
            return (Self.bandEdgesHz[band], Self.bandEdgesHz[band + 1])
        }
        let minHz: Float = 60
        let maxHz: Float = 12_000
        let ratio = maxHz / minHz
        let low = minHz * pow(ratio, Float(band) / Float(bandCount))
        let high = minHz * pow(ratio, Float(band + 1) / Float(bandCount))
        return (low, high)
    }
}
