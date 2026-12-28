import SwiftUI

struct ScreenshotNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    let id = NotchContentRegistry.Screenshot.active.id
    let viewModel: ScreenshotViewModel

    var priority: Int { NotchContentRegistry.Screenshot.active.priority }
    var allowsPressScaleEffect: Bool { false }

    var strokeColor: Color {
        LiveActivityLayout.keyline(LiveActivityColor.primary)
    }

    /// Body under the ear row: the thumbnail.
    private static let bodyHeight: CGFloat = 44

    func compactSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.expandedSize(baseWidth: baseWidth, baseHeight: baseHeight, bodyHeight: Self.bodyHeight)
    }

    func dynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        CGSize(
            width: LiveActivityLayout.expandedWidth,
            height: LiveActivityCardStyle.verticalPadding * 2 + ScreenshotNotchView.cardThumbnailHeight
        )
    }

    func compactCornerRadius(baseRadius: CGFloat) -> (top: CGFloat, bottom: CGFloat) {
        LiveActivityLayout.expandedCornerRadius
    }

    func dynamicIslandCornerRadius(baseHeight: CGFloat) -> CGFloat {
        LiveActivityLayout.expandedDynamicIslandCornerRadius(baseHeight: baseHeight)
    }

    @MainActor
    func compactView() -> AnyView {
        AnyView(ScreenshotNotchView(screenshotViewModel: viewModel))
    }
}
