import SwiftUI

/// The expanded HUD style, on the shared frame: the glyph in the left ear, the live value in the
/// right ear, and the level bar under the camera band.
struct HudExpandedContentView: View {
    @Environment(\.isNotchlessScreen) private var isNotchless
    let kind: HudPresentationKind
    let image: String
    /// The output device, or the HUD's own name. Only the island card shows it.
    let title: String
    let level: Int
    let indicatorTintStyle: HudIndicatorTintStyle
    let showsIndicatorGlow: Bool

    var body: some View {
        if isNotchless {
            card
        } else {
            notchBody
        }
    }

    private var card: some View {
        LiveActivityCard(title: title, value: "\(clampedLevel)", valueColor: LiveActivityColor.primary) {
            LiveActivityGlyph(systemName: image, tint: LiveActivityCardStyle.text)
        } content: {
            LiveActivityCardBar(
                progress: Double(clampedLevel) / 100,
                tint: HudLevelStyling.fillTint(for: clampedLevel, tintStyle: indicatorTintStyle),
                label: kind.title == title ? "" : kind.title,
                note: ""
            )
        }
    }

    private var notchBody: some View {
        LiveActivityExpandedLayout {
            LiveActivityGlyph(systemName: image, tint: LiveActivityColor.primary)
        } trailingEar: {
            Text(verbatim: "\(clampedLevel)")
                .foregroundStyle(LiveActivityColor.primary)
        } content: {
            HudLevelIndicatorView(
                level: clampedLevel,
                indicatorStyle: .bar,
                tintStyle: indicatorTintStyle,
                showsGlow: showsIndicatorGlow,
                barWidth: 0,
                barHeight: 8
            )
        }
    }

    private var clampedLevel: Int {
        max(0, min(100, level))
    }
}
