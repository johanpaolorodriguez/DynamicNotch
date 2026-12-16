import Foundation

/// Per-part battery levels a Bluetooth audio device reports (AirPods: left bud, right bud, case).
/// A part is nil when the device does not report it.
struct BluetoothBatteryParts: Equatable {
    enum Part: Hashable {
        case left
        case right
        case batteryCase
    }

    var left: Int?
    var right: Int?
    var batteryCase: Int?

    var isEmpty: Bool {
        left == nil && right == nil && batteryCase == nil
    }

    /// One reported part and its level.
    struct Reported: Identifiable, Equatable {
        let part: Part
        let level: Int

        var id: Part { part }
    }

    /// The reported parts in display order: left, right, case.
    var reported: [Reported] {
        [
            (Part.left, left),
            (Part.right, right),
            (Part.batteryCase, batteryCase)
        ].compactMap { part, level in
            level.map { Reported(part: part, level: $0) }
        }
    }

    /// The lowest reported level, shown in the right ear.
    var lowest: Int? {
        reported.map(\.level).min()
    }
}
