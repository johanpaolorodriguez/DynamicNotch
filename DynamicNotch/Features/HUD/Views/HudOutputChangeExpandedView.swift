import SwiftUI

/// Expanded alert for an output-device change: the device name and "Output changed" under the
/// ear row, the new level in the right ear, and the level bar. No controls.
struct HudOutputChangeExpandedView: View {
    @Environment(\.isNotchlessScreen) private var isNotchless
    @Environment(\.locale) private var locale

    let kind: HudPresentationKind
    let level: Int
    let deviceName: String?

    var body: some View {
        if isNotchless {
            card
        } else {
            notchBody
        }
    }

    private var card: some View {
        LiveActivityCard(
            title: deviceName ?? kind.title(locale: locale),
            value: "\(clampedLevel)",
            valueColor: LiveActivityColor.primary
        ) {
            LiveActivityGlyph(systemName: kind.symbolName(for: clampedLevel), tint: LiveActivityCardStyle.text)
        } content: {
            LiveActivityCardBar(
                progress: Double(clampedLevel) / 100,
                tint: .white,
                label: kind.title(locale: locale),
                note: locale.dn("notch.hud.outputChanged", fallback: "Output changed")
            )
        }
    }

    private var notchBody: some View {
        LiveActivityExpandedLayout {
            LiveActivityGlyph(systemName: kind.symbolName(for: clampedLevel), tint: LiveActivityColor.primary)
        } trailingEar: {
            Text(verbatim: "\(clampedLevel)")
                .foregroundStyle(LiveActivityColor.primary)
        } content: {
            VStack(alignment: .leading, spacing: 8) {
                LiveActivityTitleStack(
                    title: deviceName ?? kind.title(locale: locale),
                    subtitle: locale.dn("notch.hud.outputChanged", fallback: "Output changed")
                )
                LiveActivityProgressBar(
                    progress: Double(clampedLevel) / 100,
                    tint: LiveActivityColor.primary
                )
            }
        }
    }

    private var clampedLevel: Int {
        max(0, min(100, level))
    }
}
