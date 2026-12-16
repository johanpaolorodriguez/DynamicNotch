internal import AppKit
import QuickLookThumbnailing
import SwiftUI

enum DownloadEvent: Equatable {
    case started
    case stopped
}

struct DownloadNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    let id = NotchContentRegistry.Media.download.id
    
    let downloadViewModel: DownloadViewModel
    let settingsViewModel: SettingsViewModel
    
    var priority: Int { NotchContentRegistry.Media.download.priority }
    var isExpandable: Bool { true }
    var supportsMinimalPresentation: Bool { true }
    
    var windowLink: (@MainActor () -> Void)? {
        return {
            downloadViewModel.openPrimaryDownloadFolder()
        }
    }
    
    var strokeColor: Color {
        LiveActivityLayout.keyline(DownloadActivityFormat.tint)
    }

    /// Ear row, filename and subtitle, and the progress bar.
    private static let expandedBodyHeight: CGFloat = 52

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
        AnyView(
            DownloadNotchView(
                downloadViewModel: downloadViewModel,
                settings: settingsViewModel.mediaAndFiles
            )
        )
    }
    
    @MainActor
    func expandedView() -> AnyView {
        AnyView(DownloadExpandedNotchView(downloadViewModel: downloadViewModel))
    }
}
