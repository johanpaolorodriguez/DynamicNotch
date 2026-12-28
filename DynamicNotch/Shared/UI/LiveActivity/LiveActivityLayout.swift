//
//  LiveActivityLayout.swift
//  DynamicNotch
//
//  The shared frame every live activity uses, from the "HIG + M5 check" and "Compact + bubble"
//  columns of the design board. Keep the frame identical across activities (width, ears,
//  padding, type scale, corners) and let each activity's own main element lead inside it.
//

import SwiftUI

// MARK: - Tokens

enum LiveActivityLayout {
    /// Expanded island width. Inside the HIG's 371–408 pt range.
    static let expandedWidth: CGFloat = 380
    /// Expanded island height limits from the HIG (84–160 pt), measured from the top edge.
    static let minExpandedHeight: CGFloat = 84
    static let maxExpandedHeight: CGFloat = 160

    /// Each compact side next to the camera. Inside the HIG's 52–62 pt range.
    static let compactSideWidth: CGFloat = 56

    /// Bottom corner of the expanded island; concentric with `tileCornerRadius` at `margin`.
    static let expandedBottomCornerRadius: CGFloat = 30
    static let expandedTopCornerRadius: CGFloat = 20
    static let tileCornerRadius: CGFloat = 16
    static let margin: CGFloat = 14

    /// Horizontal inset of ears and body. The notch mask already trims 5 pt per side; the floating
    /// island uses the card's inset.
    static func horizontalPadding(isNotchless: Bool) -> CGFloat {
        isNotchless ? LiveActivityCardStyle.horizontalPadding : 22
    }

    static let bottomPadding: CGFloat = 16
    /// Gap between the ear row and the body.
    static let bodyTopSpacing: CGFloat = 6

    static func bottomPadding(isNotchless: Bool) -> CGFloat {
        isNotchless ? LiveActivityCardStyle.verticalPadding : bottomPadding
    }

    /// The compact pill and bubble on screens without a notch. The expanded island is a
    /// `LiveActivityCard`; its sizes are in `LiveActivityCardStyle`.
    enum Island {
        /// Compact pill insets.
        static let compactLeadingPadding: CGFloat = 10
        static let compactTrailingPadding: CGFloat = 12
        /// App icons, agent marks and artwork in the pill.
        static let markSize: CGFloat = 20
        /// The pill's default width: one mark and one value (136 pt at the default size). Content
        /// that needs more room widens it.
        static func defaultCompactWidth(baseWidth: CGFloat) -> CGFloat {
            baseWidth + 58
        }
        /// Hairline around the pill and the expanded island.
        static let strokeWidth: CGFloat = 1
        /// Second activity bubble: its gap to the pill.
        static let bubbleSpacing: CGFloat = 6
    }

    /// Ear glyphs (activity symbol, app mark, artwork).
    static let earGlyphSize: CGFloat = 18
    static let earArtworkSize: CGFloat = 22

    /// Keyline opacity for `strokeColor`: a thin outline in the activity's colour.
    static let keylineOpacity: Double = 0.35

    static func keyline(_ tint: Color) -> Color {
        tint.opacity(keylineOpacity)
    }

    // MARK: Sizes for NotchContentProtocol

    /// Expanded size for a body of `bodyHeight` under the ear row. The ear row is the camera
    /// band, `baseHeight` tall, so the body sits right under the hardware notch.
    static func expandedSize(baseWidth: CGFloat, baseHeight: CGFloat, bodyHeight: CGFloat) -> CGSize {
        let width = max(expandedWidth, baseWidth + compactSideWidth * 2)
        let rawHeight = baseHeight + bodyTopSpacing + bodyHeight + bottomPadding
        let height = min(max(rawHeight, minExpandedHeight), max(maxExpandedHeight, baseHeight + 40))
        return CGSize(width: width, height: height)
    }

    /// Compact size: the notch plus one 56 pt side on each side of the camera.
    static func compactSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        CGSize(width: baseWidth + compactSideWidth * 2, height: baseHeight)
    }

    /// Notchless compact: a pill in the menu bar row with no camera gap, at the default width or
    /// `contentWidth` when the content measures itself and needs more.
    static func compactDynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat, contentWidth: CGFloat? = nil) -> CGSize {
        let width = max(Island.defaultCompactWidth(baseWidth: baseWidth), contentWidth ?? 0)
        return CGSize(width: ceil(width), height: baseHeight)
    }

    static var expandedCornerRadius: (top: CGFloat, bottom: CGFloat) {
        (top: expandedTopCornerRadius, bottom: expandedBottomCornerRadius)
    }

    /// The floating island keeps all four corners round.
    static func expandedDynamicIslandCornerRadius(baseHeight: CGFloat) -> CGFloat {
        LiveActivityCardStyle.cornerRadius
    }
}

// MARK: - Type scale

/// Type scale. The HIG asks for medium weight or heavier everywhere in a live activity.
enum LiveActivityFont {
    /// First line of the body.
    static let title = Font.system(size: 15, weight: .semibold)
    /// Second line of the body, shown in `LiveActivityColor.secondary`.
    static let subtitle = Font.system(size: 15, weight: .medium)
    /// Values in the ears, tinted with the activity's colour.
    static let ear = Font.system(size: 14, weight: .semibold).monospacedDigit()
    /// The value in the floating island's compact pill.
    static let pill = Font.system(size: 14, weight: .medium).monospacedDigit()

    static func compactValue(isNotchless: Bool) -> Font { isNotchless ? pill : ear }

    /// Small row text (agent rows, list items).
    static let row = Font.system(size: 14, weight: .semibold)
    static let rowDetail = Font.system(size: 13, weight: .medium).monospacedDigit()
    /// Filled capsule button label.
    static let button = Font.system(size: 13, weight: .semibold)
}

enum LiveActivityColor {
    static let primary = Color.white
    static let secondary = Color.white.opacity(0.55)
    static let tertiary = Color.white.opacity(0.35)
    static let track = Color.white.opacity(0.15)
}

// MARK: - Notch base size environment

private struct NotchBaseSizeKey: EnvironmentKey {
    static let defaultValue = CGSize(width: 190, height: 38)
}

extension EnvironmentValues {
    /// The resting notch size (camera band). Injected by `NotchSurfaceContainerView`.
    var notchBaseSize: CGSize {
        get { self[NotchBaseSizeKey.self] }
        set { self[NotchBaseSizeKey.self] = newValue }
    }
}

// MARK: - Expanded scaffold

/// The expanded frame on the hardware notch: an ear row in the camera band (leading glyph, trailing live value)
/// and the activity's body under it. The ears hug the outer edges so they never sit under
/// the hardware notch.
struct LiveActivityExpandedLayout<LeadingEar: View, TrailingEar: View, Content: View>: View {
    @Environment(\.notchBaseSize) private var baseSize

    private let leadingEar: LeadingEar
    private let trailingEar: TrailingEar
    private let content: Content

    init(
        @ViewBuilder leadingEar: () -> LeadingEar,
        @ViewBuilder trailingEar: () -> TrailingEar,
        @ViewBuilder content: () -> Content
    ) {
        self.leadingEar = leadingEar()
        self.trailingEar = trailingEar()
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: LiveActivityLayout.bodyTopSpacing) {
            LiveActivityEarRow(leading: leadingEar, trailing: trailingEar)
                .frame(height: baseSize.height)
            content
                .frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, LiveActivityLayout.horizontalPadding(isNotchless: false))
        .padding(.bottom, LiveActivityLayout.bottomPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

extension LiveActivityExpandedLayout where TrailingEar == EmptyView {
    init(@ViewBuilder leadingEar: () -> LeadingEar, @ViewBuilder content: () -> Content) {
        self.init(leadingEar: leadingEar, trailingEar: { EmptyView() }, content: content)
    }
}

/// Leading and trailing ears either side of the camera. Each ear is limited to the space
/// outside the notch so nothing renders under the hardware cut-out.
struct LiveActivityEarRow<Leading: View, Trailing: View>: View {
    @Environment(\.notchBaseSize) private var baseSize

    let leading: Leading
    let trailing: Trailing

    var body: some View {
        GeometryReader { proxy in
            let earWidth = max(0, (proxy.size.width - baseSize.width) / 2)
            HStack(spacing: 0) {
                leading
                    .frame(width: earWidth, alignment: .leading)
                Spacer(minLength: 0)
                trailing
                    .frame(width: earWidth, alignment: .trailing)
            }
            .frame(maxHeight: .infinity)
            .font(LiveActivityFont.ear)
            .lineLimit(1)
        }
    }
}

// MARK: - Components

/// Progress ring for compact sides, bubbles and ears.
struct LiveActivityRing: View {
    let progress: Double
    let tint: Color
    var size: CGFloat = 18
    var lineWidth: CGFloat = 2.6
    /// Track behind the arc; defaults to the tint at 25%.
    var trackColor: Color? = nil
    /// Keep the stroke inside `size` (the outer edge is `size`), instead of centred on it.
    var strokesInside = false

    var body: some View {
        let inset = strokesInside ? lineWidth / 2 : 0
        ZStack {
            Circle()
                .inset(by: inset)
                .stroke(trackColor ?? tint.opacity(0.25), lineWidth: lineWidth)
            Circle()
                .inset(by: inset)
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.smooth(duration: 0.3), value: progress)
        }
        .frame(width: size, height: size)
    }
}

/// The floating island's bubble: the activity's mark inside its progress ring.
struct LiveActivityBubbleRing<Mark: View>: View {
    static var markSize: CGFloat { 15 }

    let progress: Double
    let tint: Color
    @ViewBuilder let mark: Mark

    var body: some View {
        LiveActivityRing(
            progress: progress,
            tint: tint,
            size: 28,
            lineWidth: 2,
            trackColor: .white.opacity(0.12),
            strokesInside: true
        )
        .overlay { mark }
    }
}

/// Thin progress bar under a body (Downloads, jobs).
struct LiveActivityProgressBar: View {
    let progress: Double
    let tint: Color
    var height: CGFloat = 5

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(LiveActivityColor.track)
                Capsule()
                    .fill(tint)
                    .frame(width: proxy.size.width * min(max(progress, 0), 1))
                    .animation(.smooth(duration: 0.3), value: progress)
            }
        }
        .frame(height: height)
    }
}

/// Activity glyph for the leading ear: an SF Symbol in the activity's colour, no container (HIG).
struct LiveActivityGlyph: View {
    let systemName: String
    let tint: Color
    var size: CGFloat = LiveActivityLayout.earGlyphSize

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.9, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
    }
}

/// Title and subtitle lines under the ears.
struct LiveActivityTitleStack: View {
    let title: String
    var subtitle: String?
    var subtitleTruncation: Text.TruncationMode = .tail

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(verbatim: title)
                .font(LiveActivityFont.title)
                .foregroundStyle(LiveActivityColor.primary)
                .lineLimit(1)
                .truncationMode(.middle)
            if let subtitle, !subtitle.isEmpty {
                Text(verbatim: subtitle)
                    .font(LiveActivityFont.subtitle)
                    .foregroundStyle(LiveActivityColor.secondary)
                    .lineLimit(1)
                    .truncationMode(subtitleTruncation)
            }
        }
    }
}

/// Filled capsule for the one control an activity gets (Retry, Install, Join, Pin).
/// Apple's own AirDrop alert uses a filled button, not a tinted one.
struct LiveActivityCapsuleButtonStyle: ButtonStyle {
    var tint: Color = .blue
    var foreground: Color = .white
    var height: CGFloat = 28

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(LiveActivityFont.button)
            .foregroundStyle(foreground)
            .padding(.horizontal, 14)
            .frame(height: height)
            .background(Capsule().fill(tint))
            .opacity(configuration.isPressed ? 0.75 : 1)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeInOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Round control for timers and transport (Pause, Cancel).
struct LiveActivityRoundButtonStyle: ButtonStyle {
    var tint: Color = .white
    var diameter: CGFloat = 44
    var fillOpacity: Double = 0.22

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: diameter * 0.4, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: diameter, height: diameter)
            .background(Circle().fill(tint.opacity(fillOpacity)))
            .opacity(configuration.isPressed ? 0.75 : 1)
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeInOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Status dot for agent and job rows.
struct LiveActivityStatusDot: View {
    let color: Color
    var size: CGFloat = 7

    var body: some View {
        Circle().fill(color).frame(width: size, height: size)
    }
}
