import SwiftUI

/// The expanded HUD style, on the shared frame: the glyph in the left ear, the live value in the
/// right ear, and the level bar under the camera band.
struct HudExpandedContentView: View {
    let image: String
    let level: Int
    let indicatorTintStyle: HudIndicatorTintStyle
    let showsIndicatorGlow: Bool

    var body: some View {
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
