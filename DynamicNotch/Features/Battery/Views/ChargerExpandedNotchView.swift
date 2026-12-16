import SwiftUI

/// Expanded charging view on the shared frame: a bolt in the left ear, the level in the right ear,
/// the title and plugged-in note, and the level bar. No controls.
struct ChargerExpandedNotchView: View {
    @Environment(\.locale) private var locale
    @ObservedObject var powerService: PowerService

    private var tint: Color {
        BatteryTint.color(level: powerService.batteryLevel, isLowPowerMode: powerService.isLowPowerMode)
    }

    var body: some View {
        LiveActivityExpandedLayout {
            LiveActivityGlyph(systemName: "bolt.fill", tint: tint)
        } trailingEar: {
            Text(verbatim: "\(powerService.batteryLevel)%")
                .foregroundStyle(tint)
        } content: {
            VStack(alignment: .leading, spacing: 8) {
                LiveActivityTitleStack(
                    title: locale.dn("notch.battery.charging", fallback: "Charging"),
                    subtitle: powerService.onACPower
                        ? locale.dn("notch.battery.pluggedIn", fallback: "Plugged in")
                        : nil
                )
                LiveActivityProgressBar(
                    progress: Double(max(0, min(100, powerService.batteryLevel))) / 100,
                    tint: tint
                )
            }
        }
    }
}
