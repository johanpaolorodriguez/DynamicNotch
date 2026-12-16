//
//  AirDropActiveNotchContent.swift
//  DynamicNotch
//

import SwiftUI

struct AirDropActiveNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    let id = NotchContentRegistry.DragAndDrop.airDropTransferActive.id
    let airDropViewModel: AirDropNotchViewModel
    let mediaSettings: MediaAndFilesSettingsStore

    var priority: Int { NotchContentRegistry.DragAndDrop.airDropTransferActive.priority }
    var isExpandable: Bool { true }
    var supportsMinimalPresentation: Bool { true }

    var strokeColor: Color {
        LiveActivityLayout.keyline(.blue)
    }

    /// Body under the ear row in the expanded transfer: file name, status, progress bar.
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
        AnyView(
            AirDropActiveNotchView(
                airDropViewModel: airDropViewModel
            )
        )
    }

    @MainActor
    func expandedView() -> AnyView {
        AnyView(
            AirDropExpandedActiveNotchView(
                airDropViewModel: airDropViewModel
            )
        )
    }
}
