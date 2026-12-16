import SwiftUI

enum ScreenRecordingEvent: Equatable {
    case started
    case stopped
}

struct ScreenRecordingContent: NotchContentProtocol, DynamicIslandCustomizable {
    let id = NotchContentRegistry.ScreenRecording.active.id
    let screenRecordingViewModel: ScreenRecordingViewModel
    let style: ScreenRecordingStyle

    init(
        screenRecordingViewModel: ScreenRecordingViewModel,
        style: ScreenRecordingStyle = .detailed
    ) {
        self.screenRecordingViewModel = screenRecordingViewModel
        self.style = style
    }

    @MainActor
    init(settingsViewModel: SettingsViewModel) {
        self.screenRecordingViewModel = ScreenRecordingViewModel(monitor: InactiveScreenRecordingMonitor())
        self.style = settingsViewModel.screenRecording.screenRecordingStyle
    }

    @MainActor
    init(screenRecordingViewModel: ScreenRecordingViewModel, settingsViewModel: SettingsViewModel) {
        self.screenRecordingViewModel = screenRecordingViewModel
        self.style = settingsViewModel.screenRecording.screenRecordingStyle
    }

    var priority: Int { NotchContentRegistry.ScreenRecording.active.priority }
    var isExpandable: Bool { true }
    var supportsMinimalPresentation: Bool { true }
    var strokeColor: Color { LiveActivityLayout.keyline(.red) }

    /// Body: the stop ring, 44 pt.
    private static let expandedBodyHeight: CGFloat = 44

    /// Compact style shows only the dot, so it takes one 56 pt side. Detailed takes both sides.
    func compactSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        switch style {
        case .compact:
            return .init(width: baseWidth + LiveActivityLayout.compactSideWidth, height: baseHeight)
        case .detailed:
            return LiveActivityLayout.compactSize(baseWidth: baseWidth, baseHeight: baseHeight)
        }
    }

    func dynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        switch style {
        case .compact:
            // One side of the notchless island, which has no camera gap.
            return .init(width: baseWidth + LiveActivityLayout.compactSideWidth - 6, height: baseHeight)
        case .detailed:
            return LiveActivityLayout.compactDynamicIslandSize(baseWidth: baseWidth, baseHeight: baseHeight)
        }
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
        AnyView(ScreenRecordingView(style: style, viewModel: screenRecordingViewModel))
    }

    @MainActor
    func expandedView() -> AnyView {
        AnyView(ScreenRecordingExpandedNotchView(viewModel: screenRecordingViewModel))
    }
}
