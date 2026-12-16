import SwiftUI

/// Tint for AirPods battery levels: rings and levels turn yellow under 20%, green otherwise (approved board).
enum BluetoothBatteryTint {
    static func color(for level: Int) -> Color {
        level < 20 ? .yellow : .green
    }
}
