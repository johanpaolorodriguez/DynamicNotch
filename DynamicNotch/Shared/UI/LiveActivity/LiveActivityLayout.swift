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
    /// Detached bubble diameter. Inside the HIG's 36.67–45 pt range.
    static let bubbleDiameter: CGFloat = 44

    /// Bottom corner of the expanded island; concentric with `tileCornerRadius` at `margin`.
    static let expandedBottomCornerRadius: CGFloat = 30
    static let expandedTopCornerRadius: CGFloat = 20
    static let tileCornerRadius: CGFloat = 16
    static let margin: CGFloat = 14

    /// Horizontal inset of ears and body. The notch mask already trims 5 pt per side; the floating
    /// island uses Apple's Mac Music island inset.
    static func horizontalPadding(isNotchless: Bool) -> CGFloat {
        isNotchless ? Island.horizontalPadding : 22
    }

    static let bottomPadding: CGFloat = 16
    /// Gap between the ear row and the body.
    static let bodyTopSpacing: CGFloat = 6

    static func bottomPadding(isNotchless: Bool) -> CGFloat {
        isNotchless ? Island.bottomPadding : bottomPadding
    }

    /// The floating island on screens without a notch, measured from Apple's Music island on a Mac
    /// with an island (Support 120684) and scaled to 380 pt. There is no camera, so there is no camera
    /// band: the ears become a 22 pt header, and the island has no height cap (it grows to fit).
    enum Island {
        static let cornerRadius: CGFloat = 36
        static let topPadding: CGFloat = 24
        static let horizontalPadding: CGFloat = 24
        static let bottomPadding: CGFloat = 26
        /// Header row: leading glyph, trailing live value.
        static let headerHeight: CGFloat = 22
        /// Header to body.
        static let bodySpacing: CGFloat = 12
        /// Apple's Music arrangement: a 48 pt tile beside a two-line title.
        static let tileSize: CGFloat = 48
        static let tileCornerRadius: CGFloat = 12
        static let tileTitleSpacing: CGFloat = 14
        /// Tile row to the rest of the body.
        static let tileBodySpacing: CGFloat = 18
        /// Each compact side when the content doesn't size itself (HIG: 52–62 pt).
        static let compactSideWidth: CGFloat = 52
        /// Compact pill insets, both sides.
        static let compactLeadingPadding: CGFloat = 9
        static let compactTrailingPadding: CGFloat = 9
        /// The pill's default width: the resting pill plus a compact side each way (176 pt at the
        /// default size). Content that needs more room widens it.
        static func defaultCompactWidth(baseWidth: CGFloat) -> CGFloat {
            baseWidth + LiveActivityLayout.compactSideWidth * 2 - 12
        }
        /// Hairline around the pill and the expanded island.
        static let strokeWidth: CGFloat = 1
        /// Second activity bubble: its gap to the pill.
        static let bubbleSpacing: CGFloat = 6

        /// Expanded height for a header row over a body.
        static func height(bodyHeight: CGFloat) -> CGFloat {
            topPadding + headerHeight + bodySpacing + bodyHeight + bottomPadding
        }

        /// Expanded height for the tile row over a body (`bodyHeight` 0: the tile row alone).
        static func tileHeight(bodyHeight: CGFloat) -> CGFloat {
            topPadding + tileSize + (bodyHeight > 0 ? tileBodySpacing + bodyHeight : 0) + bottomPadding
        }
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

    /// Notchless (floating island) variant: a 22 pt header instead of the camera band, Apple spacing,
    /// no height cap.
    static func expandedDynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat, bodyHeight: CGFloat) -> CGSize {
        CGSize(width: expandedWidth, height: Island.height(bodyHeight: bodyHeight))
    }

    /// Notchless island in Apple's Music arrangement: the tile row, then `bodyHeight` under it.
    static func expandedDynamicIslandTileSize(bodyHeight: CGFloat) -> CGSize {
        CGSize(width: expandedWidth, height: Island.tileHeight(bodyHeight: bodyHeight))
    }

    /// Compact size: the notch plus one 56 pt side on each side of the camera.
    static func compactSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        CGSize(width: baseWidth + compactSideWidth * 2, height: baseHeight)
    }

    /// Notchless compact: a pill in the menu bar row with no camera gap. Two 52 pt sides (the HIG
    /// minimum), or `contentWidth` when the content measures itself.
    static func compactDynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat, contentWidth: CGFloat? = nil) -> CGSize {
        let width = max(Island.defaultCompactWidth(baseWidth: baseWidth), contentWidth ?? 0)
        return CGSize(width: ceil(width), height: baseHeight)
    }

    static var expandedCornerRadius: (top: CGFloat, bottom: CGFloat) {
        (top: expandedTopCornerRadius, bottom: expandedBottomCornerRadius)
    }

    /// The floating island keeps all four corners round.
    static func expandedDynamicIslandCornerRadius(baseHeight: CGFloat) -> CGFloat {
        Island.cornerRadius
    }
}

// MARK: - Type scale

/// Type scale. The HIG asks for medium weight or heavier everywhere in a live activity.
enum LiveActivityFont {
    /// The activity's main value: timer digits, a big countdown.
    static let hero = Font.system(size: 44, weight: .medium).monospacedDigit()
    /// First line of the body.
    static let title = Font.system(size: 15, weight: .semibold)
    /// Second line of the body, shown in `LiveActivityColor.secondary`.
    static let subtitle = Font.system(size: 15, weight: .medium)
    /// Values in the ears, tinted with the activity's colour.
    static let ear = Font.system(size: 14, weight: .semibold).monospacedDigit()
    /// Small row text (agent rows, list items).
    static let row = Font.system(size: 14, weight: .semibold)
    static let rowDetail = Font.system(size: 13, weight: .medium).monospacedDigit()
    /// Title and subtitle beside the 48 pt tile on the floating island (Apple's Music arrangement).
    static let islandTitle = Font.system(size: 16, weight: .semibold)
    static let islandSubtitle = Font.system(size: 16, weight: .medium)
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

/// The expanded frame: an ear row in the camera band (leading glyph, trailing live value)
/// and the activity's body under it. The ears hug the outer edges so they never sit under
/// the hardware notch.
struct LiveActivityExpandedLayout<LeadingEar: View, TrailingEar: View, Content: View>: View {
    @Environment(\.isNotchlessScreen) private var isNotchless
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
        if isNotchless {
            islandBody
        } else {
            notchBody
        }
    }

    private var notchBody: some View {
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

    /// No camera band: the ears are a 22 pt header row, with Apple's island insets all round.
    private var islandBody: some View {
        let island = LiveActivityLayout.Island.self
        return VStack(alignment: .leading, spacing: island.bodySpacing) {
            LiveActivityEarRow(leading: leadingEar, trailing: trailingEar)
                .frame(height: island.headerHeight)
            content
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.top, island.topPadding)
        .padding(.horizontal, island.horizontalPadding)
        .padding(.bottom, island.bottomPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

/// Apple's Music arrangement for the floating island: a 48 pt tile beside a two-line title, the live
/// value in the top-right corner, then the rest of the body. Used by activities that have artwork or
/// an app icon (Now Playing, the context monitor).
struct LiveActivityIslandTileLayout<Tile: View, Title: View, Trailing: View, Content: View>: View {
    private let tile: Tile
    private let title: Title
    private let trailing: Trailing
    private let content: Content

    init(
        @ViewBuilder tile: () -> Tile,
        @ViewBuilder title: () -> Title,
        @ViewBuilder trailing: () -> Trailing,
        @ViewBuilder content: () -> Content
    ) {
        self.tile = tile()
        self.title = title()
        self.trailing = trailing()
        self.content = content()
    }

    var body: some View {
        let island = LiveActivityLayout.Island.self
        VStack(alignment: .leading, spacing: island.tileBodySpacing) {
            HStack(alignment: .center, spacing: island.tileTitleSpacing) {
                tile
                    .frame(width: island.tileSize, height: island.tileSize)
                title
                    .frame(maxWidth: .infinity, alignment: .leading)
                trailing
                    .frame(maxHeight: .infinity, alignment: .top)
            }
            .frame(height: island.tileSize)
            content
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.top, island.topPadding)
        .padding(.horizontal, island.horizontalPadding)
        .padding(.bottom, island.bottomPadding)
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
    @Environment(\.isNotchlessScreen) private var isNotchless
    @Environment(\.notchBaseSize) private var baseSize

    let leading: Leading
    let trailing: Trailing

    var body: some View {
        GeometryReader { proxy in
            let earWidth = max(0, (proxy.size.width - cameraGap) / 2)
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

    /// The width taken by the camera. The notch is centred, so on a 380 pt island each ear gets
    /// (380 − notch) / 2 minus the row's own padding. The floating island has no camera.
    private var cameraGap: CGFloat {
        isNotchless ? 0 : baseSize.width
    }
}

// MARK: - Compact scaffold

/// Compact frame: one 56 pt side each side of the camera, content pressed up against it.
/// Reuse the expanded ears here so both views keep the same placement (HIG).
struct LiveActivityCompactLayout<Leading: View, Trailing: View>: View {
    @Environment(\.isNotchlessScreen) private var isNotchless

    let leading: Leading
    let trailing: Trailing

    init(@ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
        self.leading = leading()
        self.trailing = trailing()
    }

    var body: some View {
        if isNotchless {
            HStack(spacing: 0) {
                leading
                Spacer(minLength: 0)
                trailing
            }
            .padding(.leading, LiveActivityLayout.Island.compactLeadingPadding)
            .padding(.trailing, LiveActivityLayout.Island.compactTrailingPadding)
            .font(LiveActivityFont.ear)
            .lineLimit(1)
        } else {
            HStack(spacing: 0) {
                leading
                    .frame(width: sideContentWidth, alignment: .leading)
                Spacer(minLength: 0)
                trailing
                    .frame(width: sideContentWidth, alignment: .trailing)
            }
            .padding(.horizontal, 14)
            .font(LiveActivityFont.ear)
            .lineLimit(1)
        }
    }

    private var sideContentWidth: CGFloat {
        LiveActivityLayout.compactSideWidth - 14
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
