import SwiftUI

struct FullPowerNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    let id = NotchContentRegistry.Power.fullPower.id
    let powerService: PowerService
    let settingsViewModel: SettingsViewModel
    
    var priority: Int { NotchContentRegistry.Power.fullPower.priority }

    private var style: BatteryNotificationStyle {
        settingsViewModel.battery.fullPowerStyle
    }

    var strokeColor: Color {
        LiveActivityLayout.keyline(powerService.isLowPowerMode ? .yellow : .green)
    }

    /// Body under the ear row in the detail style: the level bar, title and status line.
    private static let detailBodyHeight: CGFloat = 50

    func compactCornerRadius(baseRadius: CGFloat) -> (top: CGFloat, bottom: CGFloat) {
        if style == .compact {
            return (top: baseRadius - 4, bottom: baseRadius)
        }
        return LiveActivityLayout.expandedCornerRadius
    }

    func compactSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        if style == .compact {
            return .init(width: baseWidth + 180, height: baseHeight)
        }
        return LiveActivityLayout.expandedSize(baseWidth: baseWidth, baseHeight: baseHeight, bodyHeight: Self.detailBodyHeight)
    }

    func dynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        if style == .compact {
            return .init(width: baseWidth + 170, height: baseHeight)
        }
        return LiveActivityLayout.expandedDynamicIslandSize(baseWidth: baseWidth, baseHeight: baseHeight, bodyHeight: Self.detailBodyHeight)
    }

    func dynamicIslandCornerRadius(baseHeight: CGFloat) -> CGFloat {
        if style == .compact {
            return baseHeight * 0.5
        }
        return LiveActivityLayout.expandedDynamicIslandCornerRadius(baseHeight: baseHeight)
    }

    @MainActor
    func compactView() -> AnyView {
        AnyView(
            FullPowerNotchView(
                powerService: powerService,
                style: style
            )
        )
    }
}
