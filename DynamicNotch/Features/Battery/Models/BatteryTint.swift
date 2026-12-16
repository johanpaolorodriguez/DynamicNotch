import SwiftUI

/// Tint for the charging alert and its level: Low Power Mode is yellow, below 10% is red, otherwise green.
enum BatteryTint {
    static func color(level: Int, isLowPowerMode: Bool) -> Color {
        if isLowPowerMode { return .yellow }
        if level < 10 { return .red }
        return .green
    }
}
