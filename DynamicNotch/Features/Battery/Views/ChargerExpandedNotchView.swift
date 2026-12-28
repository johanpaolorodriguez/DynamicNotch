import SwiftUI

/// Expanded charging view on the shared frame: a bolt in the left ear, the level in the right ear,
/// the title and plugged-in note, and the level bar. No controls.
struct ChargerExpandedNotchView: View {
    @Environment(\.isNotchlessScreen) private var isNotchless
    @Environment(\.locale) private var locale
    @ObservedObject var powerService: PowerService

    private var tint: Color {
        BatteryTint.color(level: powerService.batteryLevel, isLowPowerMode: powerService.isLowPowerMode)
    }

    var body: some View {
        if isNotchless {
            card
        } else {
            notchBody
        }
    }

    private var card: some View {
        LiveActivityCard(
            title: locale.dn("notch.battery.charging", fallback: "Charging"),
            value: "\(powerService.batteryLevel)%",
            valueColor: tint
        ) {
            LiveActivityGlyph(systemName: "bolt.fill", tint: tint)
        } content: {
            LiveActivityCardBar(
                progress: Double(powerService.batteryLevel) / 100,
                tint: tint,
                label: sourceText,
                note: timeToFullText ?? ""
            )
        }
    }

    /// "Full in 48 min", once macOS has an estimate.
    private var timeToFullText: String? {
        guard let seconds = powerService.timeToFull else { return nil }
        let minutes = Int(seconds / 60)
        let text = minutes >= 60 ? String(format: "%dh %02dm", minutes / 60, minutes % 60) : "\(minutes) min"
        return locale.dnFormat("notch.battery.fullIn", fallback: "Full in %@", text)
    }

    /// "96 W adapter", or "Plugged in" when the adapter doesn't report its power.
    private var sourceText: String {
        if let watts = powerService.adapterWatts {
            return locale.dnFormat("notch.battery.adapter", fallback: "%d W adapter", watts)
        }
        return powerService.onACPower ? locale.dn("notch.battery.pluggedIn", fallback: "Plugged in") : ""
    }

    private var notchBody: some View {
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
