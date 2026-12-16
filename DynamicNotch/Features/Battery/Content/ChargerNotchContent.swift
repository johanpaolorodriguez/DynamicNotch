import SwiftUI

enum PowerEvent: Equatable {
    case charger
    case lowPower
    case fullPower
}

/// Plugging in is not an essential update (HIG), so the alert is compact: a bolt and the level.
/// The expanded view opens only when the user clicks it.
struct ChargerNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    let id = NotchContentRegistry.Power.charger.id
    let powerService: PowerService
    let settingsViewModel: SettingsViewModel

    var priority: Int { NotchContentRegistry.Power.charger.priority }

    var isExpandable: Bool { true }

    private var tint: Color {
        BatteryTint.color(level: powerService.batteryLevel, isLowPowerMode: powerService.isLowPowerMode)
    }

    var strokeColor: Color {
        LiveActivityLayout.keyline(tint)
    }

    /// Body under the ear row in the expanded view: the title, the plugged-in note, the level bar.
    private static let expandedBodyHeight: CGFloat = 50

    func compactSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.compactSize(baseWidth: baseWidth, baseHeight: baseHeight)
    }

    func dynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.compactDynamicIslandSize(baseWidth: baseWidth, baseHeight: baseHeight)
    }

    func expandedSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.expandedSize(baseWidth: baseWidth, baseHeight: baseHeight, bodyHeight: Self.expandedBodyHeight)
    }

    func expandedDynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.expandedDynamicIslandSize(baseWidth: baseWidth, baseHeight: baseHeight, bodyHeight: Self.expandedBodyHeight)
    }

    func expandedCornerRadius(baseRadius: CGFloat) -> (top: CGFloat, bottom: CGFloat) {
        LiveActivityLayout.expandedCornerRadius
    }

    func expandedDynamicIslandCornerRadius(baseHeight: CGFloat) -> CGFloat {
        LiveActivityLayout.expandedDynamicIslandCornerRadius(baseHeight: baseHeight)
    }

    @MainActor
    func compactView() -> AnyView {
        AnyView(ChargerNotchView(powerService: powerService))
    }

    @MainActor
    func expandedView() -> AnyView {
        AnyView(ChargerExpandedNotchView(powerService: powerService))
    }
}
