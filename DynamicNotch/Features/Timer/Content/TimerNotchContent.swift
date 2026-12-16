internal import AppKit
import SwiftUI

struct TimerNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    let id: String
    let source: TimerSource
    let settingsViewModel: SettingsViewModel?

    var priority: Int {
        switch source {
        case .system:
            return NotchContentRegistry.Media.timer.priority
        case .local:
            return NotchContentRegistry.Media.localTimer.priority
        }
    }
    
    var strokeColor: Color {
        LiveActivityLayout.keyline(.orange)
    }

    var isExpandable: Bool { true }
    var supportsMinimalPresentation: Bool { true }

    var windowLink: (@MainActor () -> Void)? {
        switch source {
        case .system:
            return {
                Self.openClockApp()
            }
        case .local:
            return nil
        }
    }

    @MainActor
    static func openClockApp() {
        if let runningTimerURL = URL(string: "clock-timer-running:"), NSWorkspace.shared.open(runningTimerURL) {
            return
        }
        ApplicationActivator.shared.openOrActivate(bundleIdentifier: "com.apple.clock")
    }

    init(source: TimerSource, settingsViewModel: SettingsViewModel? = nil) {
        self.source = source
        self.settingsViewModel = settingsViewModel
        switch source {
        case .system:
            self.id = NotchContentRegistry.Media.timer.id
        case .local:
            self.id = NotchContentRegistry.Media.localTimer.id
        }
    }

    init(timerViewModel: TimerViewModel, settingsViewModel: SettingsViewModel) {
        self.source = .system(timerViewModel)
        self.settingsViewModel = settingsViewModel
        self.id = NotchContentRegistry.Media.timer.id
    }

    func compactSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.compactSize(baseWidth: baseWidth, baseHeight: baseHeight)
    }

    func dynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.compactDynamicIslandSize(baseWidth: baseWidth, baseHeight: baseHeight)
    }

    /// Body: the 44 pt digits beside the 44 pt round controls.
    private static let expandedBodyHeight: CGFloat = 52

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
        AnyView(TimerNotchView(source: source))
    }

    @MainActor
    func expandedView() -> AnyView {
        AnyView(TimerExpandedNotchView(source: source))
    }
}

extension TimerNotchContent {
    var minimalTimerSize: CGFloat {
        switch source.formattedTime(at: .now) {
        case let value where value.contains("h"):
            return 150
        case let value where value.contains(":") || value.hasSuffix("m"):
            return 110
        default:
            return 170
        }
    }
}

