//
//  LiveActivityCard.swift
//  DynamicNotch
//
//  The expanded island on screens without a notch, from column 12 ("T3 card style") of the design
//  board, with column 15's header: a dark gradient card with a grey outline, one 14 pt header row,
//  36 pt progress bars with their text inside, and grey buttons. The mark on the left and the value on
//  the right keep the place and colour they have in the compact pill; everything else is grey.
//  Activities build their island view from these pieces; the hardware notch uses
//  `LiveActivityExpandedLayout` instead.
//

import SwiftUI

// MARK: - Tokens

enum LiveActivityCardStyle {
    static let cornerRadius: CGFloat = 28
    static let verticalPadding: CGFloat = 19
    static let horizontalPadding: CGFloat = 21

    static let headerHeight: CGFloat = 20
    /// The header grows to fit a pill button.
    static let pillHeight: CGFloat = 27
    static let iconSize: CGFloat = 20
    static let iconSpacing: CGFloat = 10
    /// Detail line under the title, including its 2 pt gap.
    static let detailHeight: CGFloat = 18
    /// Header to bar or tiles.
    static let bodySpacing: CGFloat = 12

    static let barHeight: CGFloat = 36
    static let tileHeight: CGFloat = 64
    static let tileSpacing: CGFloat = 8
    /// Bars, tiles, artwork and thumbnails.
    static let innerCornerRadius: CGFloat = 9

    static let rowHeight: CGFloat = 20
    static let rowSpacing: CGFloat = 4
    static let rowsTopSpacing: CGFloat = 10

    static let text = Color(white: 0.835)       // #D5D5D5
    static let secondary = Color(white: 0.6)    // #999999
    static let barDetail = Color.white.opacity(0.68)
    static let warning = Color(red: 1, green: 0.42, blue: 0.455) // #FF6B74
    static let fill = Color.white.opacity(0.06)
    static let buttonFill = Color.white.opacity(0.11)
    static let outline = Color(white: 0.125)    // #202020

    static let surface = LinearGradient(
        stops: [
            .init(color: Color(white: 0.07), location: 0),
            .init(color: Color(white: 0.047), location: 0.45),
            .init(color: .black, location: 0.85)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// The header's title and value, the size of the compact pill's value.
    static let headerFont = Font.system(size: 14, weight: .medium).monospacedDigit()
    /// Labels in bars and rows.
    static let titleFont = Font.system(size: 13, weight: .medium)
    static let bodyFont = Font.system(size: 13).monospacedDigit()
    static let buttonFont = Font.system(size: 12, weight: .medium)

    static func rowsHeight(count: Int) -> CGFloat {
        guard count > 0 else { return 0 }
        return CGFloat(count) * rowHeight + CGFloat(count - 1) * rowSpacing
    }

    /// Island size for a `LiveActivityCard` with the same parts.
    static func size(
        hasDetail: Bool = false,
        hasPill: Bool = false,
        bodyHeight: CGFloat = 0,
        bodySpacing: CGFloat = bodySpacing
    ) -> CGSize {
        var height = verticalPadding * 2 + (hasPill ? pillHeight : headerHeight)
        if hasDetail { height += detailHeight }
        if bodyHeight > 0 { height += bodySpacing + bodyHeight }
        return CGSize(width: LiveActivityLayout.expandedWidth, height: height)
    }
}

extension View {
    /// The card's insets, for activities that lay out their own content (Now Playing, Screenshot).
    func liveActivityCardInsets() -> some View {
        padding(.vertical, LiveActivityCardStyle.verticalPadding)
            .padding(.horizontal, LiveActivityCardStyle.horizontalPadding)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

// MARK: - Card

/// Header row (icon, title, value, optional control), an optional detail line under the title,
/// then the activity's bar, tiles or rows.
struct LiveActivityCard<Icon: View, Control: View, Content: View>: View {
    private let title: String
    private let value: String?
    private let valueColor: Color
    private let detail: String?
    private let bodySpacing: CGFloat
    private let icon: Icon
    private let control: Control
    private let content: Content

    init(
        title: String,
        value: String? = nil,
        valueColor: Color = LiveActivityCardStyle.secondary,
        detail: String? = nil,
        bodySpacing: CGFloat = LiveActivityCardStyle.bodySpacing,
        @ViewBuilder icon: () -> Icon,
        @ViewBuilder control: () -> Control,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.value = value
        self.valueColor = valueColor
        self.detail = detail
        self.bodySpacing = bodySpacing
        self.icon = icon()
        self.control = control()
        self.content = content()
    }

    var body: some View {
        let style = LiveActivityCardStyle.self
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: style.iconSpacing) {
                icon
                    .frame(width: style.iconSize, height: style.iconSize)
                Text(verbatim: title)
                    .font(style.headerFont)
                    .foregroundStyle(style.text)
                    .truncationMode(.middle)
                Spacer(minLength: 0)
                if let value, !value.isEmpty {
                    Text(verbatim: value)
                        .font(style.headerFont)
                        .foregroundStyle(valueColor)
                        .layoutPriority(1)
                        .contentTransition(.numericText())
                }
                control
            }
            .frame(minHeight: style.headerHeight)

            if let detail, !detail.isEmpty {
                Text(verbatim: detail)
                    .foregroundStyle(style.secondary)
                    .frame(height: style.detailHeight, alignment: .bottom)
                    .padding(.leading, style.iconSize + style.iconSpacing)
            }

            if Content.self != EmptyView.self {
                content
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, bodySpacing)
            }
        }
        .font(style.bodyFont)
        .lineLimit(1)
        .liveActivityCardInsets()
    }
}

extension LiveActivityCard where Control == EmptyView {
    init(
        title: String,
        value: String? = nil,
        valueColor: Color = LiveActivityCardStyle.secondary,
        detail: String? = nil,
        bodySpacing: CGFloat = LiveActivityCardStyle.bodySpacing,
        @ViewBuilder icon: () -> Icon,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            title: title, value: value, valueColor: valueColor, detail: detail, bodySpacing: bodySpacing,
            icon: icon, control: { EmptyView() }, content: content
        )
    }
}

extension LiveActivityCard where Content == EmptyView {
    init(
        title: String,
        value: String? = nil,
        valueColor: Color = LiveActivityCardStyle.secondary,
        detail: String? = nil,
        @ViewBuilder icon: () -> Icon,
        @ViewBuilder control: () -> Control
    ) {
        self.init(
            title: title, value: value, valueColor: valueColor, detail: detail,
            icon: icon, control: control, content: { EmptyView() }
        )
    }
}

extension LiveActivityCard where Control == EmptyView, Content == EmptyView {
    init(
        title: String,
        value: String? = nil,
        valueColor: Color = LiveActivityCardStyle.secondary,
        detail: String? = nil,
        @ViewBuilder icon: () -> Icon
    ) {
        self.init(
            title: title, value: value, valueColor: valueColor, detail: detail,
            icon: icon, control: { EmptyView() }, content: { EmptyView() }
        )
    }
}

// MARK: - Pieces

/// 36 pt progress bar with its name, detail and value inside. `note` takes the right end, in grey, when
/// the header already shows the value.
struct LiveActivityCardBar: View {
    let progress: Double
    let tint: Color
    var label: String = ""
    var detail: String = ""
    var value: String?
    var note: String?
    var noteColor: Color = LiveActivityCardStyle.barDetail

    private var fraction: Double { min(max(progress, 0), 1) }

    var body: some View {
        let style = LiveActivityCardStyle.self
        HStack(spacing: 6) {
            if !label.isEmpty {
                Text(verbatim: label)
                    .font(style.titleFont)
                    .foregroundStyle(style.text)
                    .truncationMode(.middle)
            }
            if !detail.isEmpty {
                Text(verbatim: detail)
                    .foregroundStyle(style.barDetail)
                    .layoutPriority(1)
            }
            Spacer(minLength: 0)
            if let note {
                Text(verbatim: note)
                    .foregroundStyle(noteColor)
                    .contentTransition(.numericText())
                    .layoutPriority(2)
            } else {
                Text(verbatim: value ?? "\(Int((fraction * 100).rounded()))%")
                    .font(style.titleFont.monospacedDigit())
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                    .layoutPriority(2)
            }
        }
        .font(style.bodyFont)
        .lineLimit(1)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity)
        .frame(height: style.barHeight)
        .background {
            GeometryReader { proxy in
                Rectangle()
                    // White is dimmed so the grey fill keeps its label readable.
                    .fill((tint == .white ? LiveActivityCardStyle.secondary : tint).opacity(0.42))
                    .frame(width: proxy.size.width * fraction)
                    .animation(.smooth(duration: 0.3), value: fraction)
            }
            .background(style.fill)
        }
        .clipShape(RoundedRectangle(cornerRadius: style.innerCornerRadius, style: .continuous))
    }
}

/// Grey labelled pill, the one control in a header row (Stop, Install, Retry, Pin, Join).
struct LiveActivityCardPillStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(LiveActivityCardStyle.buttonFont)
            .foregroundStyle(LiveActivityCardStyle.text)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 12)
            .frame(height: LiveActivityCardStyle.pillHeight)
            .background(Capsule().fill(LiveActivityCardStyle.buttonFill))
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.75 : 1)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeInOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Sub-task row: status dot, name, detail, trailing time.
struct LiveActivityCardRow<Trailing: View>: View {
    let color: Color
    let title: String
    var detail: String = ""
    @ViewBuilder let trailing: Trailing

    var body: some View {
        let style = LiveActivityCardStyle.self
        HStack(spacing: style.iconSpacing) {
            LiveActivityStatusDot(color: color, size: 6)
                .frame(width: style.iconSize)
            Text(verbatim: title)
                .font(style.titleFont)
                .foregroundStyle(style.text)
                .layoutPriority(1)
            if !detail.isEmpty {
                Text(verbatim: detail)
                    .foregroundStyle(style.secondary)
            }
            Spacer(minLength: 0)
            trailing
                .foregroundStyle(style.secondary)
                .layoutPriority(2)
        }
        .font(style.bodyFont)
        .lineLimit(1)
        .frame(height: style.rowHeight)
    }
}

// MARK: - Preview

#if DEBUG
/// Every piece and its states on one page.
struct LiveActivityCardGallery: View {
    var body: some View {
        VStack(spacing: 16) {
            card(LiveActivityCardStyle.size(bodyHeight: LiveActivityCardStyle.barHeight)) {
                LiveActivityCard(title: "Downloads", value: "60%", valueColor: .blue) {
                    LiveActivityGlyph(systemName: "arrow.down.doc", tint: .blue)
                } content: {
                    LiveActivityCardBar(progress: 0.6, tint: .blue, label: "DebugExportBigFileNameFinal.zip", detail: "7.7 of 12.8 MB", note: "4 s left")
                }
            }
            card(LiveActivityCardStyle.size(hasDetail: true, hasPill: true)) {
                LiveActivityCard(
                    title: "Deploy failed", value: "exit 1", valueColor: .red,
                    detail: "pnpm deploy · click for log"
                ) {
                    LiveActivityGlyph(systemName: "xmark", tint: .red)
                } control: {
                    Button("Retry") {}.buttonStyle(LiveActivityCardPillStyle())
                }
            }
            card(LiveActivityCardStyle.size(hasDetail: true)) {
                LiveActivityCard(title: "app build", value: "2:14", valueColor: .blue, detail: "pnpm -C app build · started 15:42") {
                    LiveActivityGlyph(systemName: "terminal", tint: .blue)
                }
            }
            card(LiveActivityCardStyle.size(
                bodyHeight: LiveActivityCardStyle.barHeight + LiveActivityCardStyle.rowsTopSpacing + LiveActivityCardStyle.rowsHeight(count: 2)
            )) {
                LiveActivityCard(title: "ClimbWell · Onboarding", value: "50%", valueColor: .green) {
                    LiveActivityGlyph(systemName: "iphone", tint: .green)
                } content: {
                    VStack(spacing: LiveActivityCardStyle.rowsTopSpacing) {
                        LiveActivityCardBar(progress: 0.5, tint: .green, label: "iPhone 17", detail: "flow 3 of 6", note: "3 queued")
                        VStack(spacing: LiveActivityCardStyle.rowSpacing) {
                            LiveActivityCardRow(color: .blue, title: "Onboarding", detail: "step 4 of 7") { Text(verbatim: "0:48") }
                            LiveActivityCardRow(color: .green, title: "Paywall, Settings", detail: "done") { Text(verbatim: "2:07") }
                        }
                    }
                }
            }
        }
        .padding(32)
        .background(Color(red: 0.54, green: 0.44, blue: 0.56))
        .environment(\.isNotchlessScreen, true)
    }

    private func card(_ size: CGSize, @ViewBuilder content: () -> some View) -> some View {
        content()
            .frame(width: size.width, height: size.height)
            .background {
                NotchBackgroundSurface(
                    topCornerRadius: 0,
                    bottomCornerRadius: 0,
                    isDynamicIsland: true,
                    dynamicIslandCornerRadius: LiveActivityCardStyle.cornerRadius,
                    strokeColor: LiveActivityCardStyle.outline,
                    strokeWidth: 1
                )
            }
    }
}

#Preview("Live activity card") {
    LiveActivityCardGallery()
}
#endif
