import SwiftUI

enum HudEvent: Equatable {
    case display(Int)
    case keyboard(Int)
    case volume(level: Int, deviceName: String?)
    /// The default output device changed (headphones connected, output switched). Opens the expanded alert.
    case outputChanged(level: Int, deviceName: String?)

    static func volume(_ level: Int) -> HudEvent {
        return .volume(level: level, deviceName: nil)
    }
}

struct HudNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    var id: String { kind.sharedContentID }
    var priority: Int { NotchContentPriority.default }
    
    let kind: HudPresentationKind
    let style: HudStyle
    let indicatorStyle: HudIndicatorStyle
    let applicationSettings: ApplicationSettingsStore?
    
    let level: Int
    let deviceName: String?
    let indicatorTintStyle: HudIndicatorTintStyle
    let showsIndicatorGlow: Bool
    let usesColoredLevelStroke: Bool
    /// `true` for an output-device change: the alert opens expanded (device name, level bar) and has no controls.
    let presentsOutputChange: Bool

    /// Output-change alerts keep the shared keyline; key-press HUDs keep the user's level-colour stroke setting.
    var strokeColor: Color {
        presentsOutputChange
            ? LiveActivityLayout.keyline(LiveActivityColor.primary)
            : HudLevelStyling.strokeTint(for: level, isEnabled: usesColoredLevelStroke)
    }

    var isExpandable: Bool { presentsOutputChange }
    var expandsWhenShownAsAlert: Bool { presentsOutputChange }

    /// Body under the ear row in the expanded HUD style: the level bar.
    private static let expandedStyleBodyHeight: CGFloat = 8
    /// Body under the ear row for an output change: device name, subtitle, level bar.
    private static let outputChangeBodyHeight: CGFloat = 50

    init(
        kind: HudPresentationKind,
        level: Int,
        style: HudStyle = .compact,
        indicatorStyle: HudIndicatorStyle = .bar,
        indicatorTintStyle: HudIndicatorTintStyle = .levelColor,
        showsIndicatorGlow: Bool = true,
        usesColoredLevelStroke: Bool = false,
        deviceName: String? = nil,
        presentsOutputChange: Bool = false,
        applicationSettings: ApplicationSettingsStore? = nil
    ) {
        self.kind = kind
        self.level = level
        self.style = style
        self.indicatorStyle = indicatorStyle
        self.indicatorTintStyle = indicatorTintStyle
        self.showsIndicatorGlow = showsIndicatorGlow
        self.usesColoredLevelStroke = usesColoredLevelStroke
        self.deviceName = deviceName
        self.presentsOutputChange = presentsOutputChange
        self.applicationSettings = applicationSettings
    }

    func compactCornerRadius(baseRadius: CGFloat) -> (top: CGFloat, bottom: CGFloat) {
        if style == .expanded {
            return LiveActivityLayout.expandedCornerRadius
        } else {
            return (top: baseRadius - 4, bottom: baseRadius)
        }
    }

    func expandedCornerRadius(baseRadius: CGFloat) -> (top: CGFloat, bottom: CGFloat) {
        LiveActivityLayout.expandedCornerRadius
    }

    func dynamicIslandCornerRadius(baseHeight: CGFloat) -> CGFloat {
        if style == .expanded {
            return LiveActivityLayout.expandedDynamicIslandCornerRadius(baseHeight: baseHeight)
        }
        return baseHeight * 0.5
    }

    func expandedDynamicIslandCornerRadius(baseHeight: CGFloat) -> CGFloat {
        LiveActivityLayout.expandedDynamicIslandCornerRadius(baseHeight: baseHeight)
    }

    func compactSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        switch style {
        case .compact:
            return LiveActivityLayout.compactSize(baseWidth: baseWidth, baseHeight: baseHeight)
        case .standard:
            return .init(width: baseWidth + standardWidthOffset, height: baseHeight)
        case .expanded:
            return LiveActivityLayout.expandedSize(
                baseWidth: baseWidth,
                baseHeight: baseHeight,
                bodyHeight: Self.expandedStyleBodyHeight
            )
        }
    }

    func dynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        switch style {
        case .compact:
            return LiveActivityLayout.compactDynamicIslandSize(baseWidth: baseWidth, baseHeight: baseHeight)
        case .standard:
            return .init(width: baseWidth + standardDynamicIslandWidthOffset, height: baseHeight)
        case .expanded:
            return LiveActivityLayout.expandedDynamicIslandSize(
                baseWidth: baseWidth,
                baseHeight: baseHeight,
                bodyHeight: Self.expandedStyleBodyHeight
            )
        }
    }

    func expandedSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        guard presentsOutputChange else { return compactSize(baseWidth: baseWidth, baseHeight: baseHeight) }
        return LiveActivityLayout.expandedSize(
            baseWidth: baseWidth,
            baseHeight: baseHeight,
            bodyHeight: Self.outputChangeBodyHeight
        )
    }

    func expandedDynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        guard presentsOutputChange else { return dynamicIslandSize(baseWidth: baseWidth, baseHeight: baseHeight) }
        return LiveActivityLayout.expandedDynamicIslandSize(
            baseWidth: baseWidth,
            baseHeight: baseHeight,
            bodyHeight: Self.outputChangeBodyHeight
        )
    }

    @MainActor
    func expandedView() -> AnyView {
        guard presentsOutputChange else { return compactView() }
        return AnyView(HudOutputChangeExpandedView(kind: kind, level: level, deviceName: deviceName))
    }

    @MainActor
    func compactView() -> AnyView {
        AnyView(
            HudContentView(
                kind: kind,
                image: kind.symbolName(for: level),
                text: deviceName ?? kind.title,
                level: level,
                style: style,
                indicatorStyle: indicatorStyle,
                indicatorTintStyle: indicatorTintStyle,
                showsIndicatorGlow: showsIndicatorGlow
            )
        )
    }
    
    /// The standard style keeps its wider label-and-bar layout, so it sits outside the 56 pt compact sides.
    private var standardWidthOffset: CGFloat {
        switch indicatorStyle {
        case .bar:
            return kind == .keyboard ? 150 : 140
        case .circle:
            return 140
        }
    }

    private var standardDynamicIslandWidthOffset: CGFloat {
        switch indicatorStyle {
        case .bar:
            return kind == .keyboard ? 140 : 130
        case .circle:
            return 125
        }
    }
}
