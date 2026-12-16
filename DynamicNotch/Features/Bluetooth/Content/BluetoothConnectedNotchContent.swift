import SwiftUI

enum BluetoothEvent: Equatable {
    case connected
}

struct BluetoothConnectedNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    let id = NotchContentRegistry.Bluetooth.bluetooth.id
    let bluetoothViewModel: BluetoothViewModel
    let settings: ConnectivitySettingsStore
    let applicationSettings: ApplicationSettingsStore

    var priority: Int { NotchContentRegistry.Bluetooth.bluetooth.priority }

    /// Body under the ear row in the detailed style: a ring per part.
    private static let detailedBodyHeight: CGFloat = 50

    var strokeColor: Color {
        guard settings.bluetoothAppearanceStyle.supportsBatteryPresentation,
              settings.isBluetoothBatteryStrokeEnabled,
              let level = bluetoothViewModel.lowestBatteryLevel else {
            return LiveActivityLayout.keyline(LiveActivityColor.primary)
        }
        return LiveActivityLayout.keyline(BluetoothBatteryTint.color(for: level))
    }

    func compactCornerRadius(baseRadius: CGFloat) -> (top: CGFloat, bottom: CGFloat) {
        switch settings.bluetoothAppearanceStyle {
        case .compact:
            return (top: baseRadius - 4, bottom: baseRadius)
        case .detailed:
            return LiveActivityLayout.expandedCornerRadius
        }
    }

    func compactSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        switch settings.bluetoothAppearanceStyle {
        case .compact:
            return LiveActivityLayout.compactSize(baseWidth: baseWidth, baseHeight: baseHeight)
        case .detailed:
            return LiveActivityLayout.expandedSize(baseWidth: baseWidth, baseHeight: baseHeight, bodyHeight: Self.detailedBodyHeight)
        }
    }

    func dynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        switch settings.bluetoothAppearanceStyle {
        case .compact:
            return LiveActivityLayout.compactDynamicIslandSize(baseWidth: baseWidth, baseHeight: baseHeight)
        case .detailed:
            return LiveActivityLayout.expandedDynamicIslandSize(baseWidth: baseWidth, baseHeight: baseHeight, bodyHeight: Self.detailedBodyHeight)
        }
    }

    func dynamicIslandCornerRadius(baseHeight: CGFloat) -> CGFloat {
        switch settings.bluetoothAppearanceStyle {
        case .compact:
            return baseHeight * 0.5
        case .detailed:
            return LiveActivityLayout.expandedDynamicIslandCornerRadius(baseHeight: baseHeight)
        }
    }

    @MainActor
    func compactView() -> AnyView {
        AnyView(
            BluetoothConnectedNotchView(
                bluetoothViewModel: bluetoothViewModel,
                settings: settings,
                applicationSettings: applicationSettings
            )
        )
    }
}
