import CoreAudio
import Foundation

/// Asks CoreAudio whether an app is sending sound to an output right now. Browsers report one tab's
/// media at a time, so a paused tab can hide another tab that is still playing.
enum PlaybackSourceAudioProbe {
    static func isOutputtingAudio(_ source: NowPlayingPlaybackSource?) -> Bool {
        guard let source else { return false }

        return audioProcessIDs().contains { process in
            guard value(kAudioProcessPropertyIsRunningOutput, of: process, default: UInt32(0)) != 0 else {
                return false
            }
            return matches(
                source,
                processIdentifier: Int(value(kAudioProcessPropertyPID, of: process, default: pid_t(0))),
                bundleIdentifier: bundleIdentifier(of: process)
            )
        }
    }

    /// The app itself, or one of its helper processes (Chrome plays from `com.google.Chrome.helper`).
    static func matches(
        _ source: NowPlayingPlaybackSource,
        processIdentifier: Int,
        bundleIdentifier: String?
    ) -> Bool {
        if let sourcePID = source.validProcessIdentifier, sourcePID == processIdentifier { return true }
        guard let sourceBundle = source.preferredBundleIdentifier, let bundleIdentifier else { return false }
        return bundleIdentifier == sourceBundle || bundleIdentifier.hasPrefix(sourceBundle + ".")
    }

    private static func audioProcessIDs() -> [AudioObjectID] {
        var address = address(kAudioHardwarePropertyProcessObjectList)
        let system = AudioObjectID(kAudioObjectSystemObject)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else { return [] }

        var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &ids) == noErr else { return [] }
        return Array(ids.prefix(Int(size) / MemoryLayout<AudioObjectID>.size))
    }

    private static func value<T: BitwiseCopyable>(
        _ selector: AudioObjectPropertySelector,
        of object: AudioObjectID,
        default defaultValue: T
    ) -> T {
        var address = address(selector)
        var result = defaultValue
        var size = UInt32(MemoryLayout<T>.size)
        guard AudioObjectGetPropertyData(object, &address, 0, nil, &size, &result) == noErr else {
            return defaultValue
        }
        return result
    }

    private static func bundleIdentifier(of object: AudioObjectID) -> String? {
        var address = address(kAudioProcessPropertyBundleID)
        var result: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(object, &address, 0, nil, &size, &result) == noErr else { return nil }
        return result?.takeRetainedValue() as String?
    }

    private static func address(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
    }
}
