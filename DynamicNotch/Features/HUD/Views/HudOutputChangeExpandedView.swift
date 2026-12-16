import SwiftUI

/// Expanded alert for an output-device change: the device name and "Output changed" under the
/// ear row, the new level in the right ear, and the level bar. No controls.
struct HudOutputChangeExpandedView: View {
    @Environment(\.locale) private var locale

    let kind: HudPresentationKind
    let level: Int
    let deviceName: String?

    var body: some View {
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
