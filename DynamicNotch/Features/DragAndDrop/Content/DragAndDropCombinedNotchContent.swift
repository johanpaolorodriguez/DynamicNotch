//
//  DragAndDropCombinedNotchContent.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/25/26.
//

import SwiftUI

struct DragAndDropCombinedNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    let id = NotchContentRegistry.DragAndDrop.combined.id

    let airDropViewModel: AirDropNotchViewModel
    let settingsViewModel: SettingsViewModel

    var priority: Int { NotchContentRegistry.DragAndDrop.combined.priority }

    /// The keyline follows the hovered target's colour.
    var strokeColor: Color {
        switch airDropViewModel.targetedDropTarget {
        case .airDrop:
            return LiveActivityLayout.keyline(DragAndDropTarget.airDrop.color)

        case .tray:
            return LiveActivityLayout.keyline(DragAndDropTarget.tray.color)

        case nil:
            return LiveActivityLayout.keyline(LiveActivityColor.primary)
        }
    }

    /// The drop frame is the shared 380 pt expanded frame, with both tiles as its body.
    func compactCornerRadius(baseRadius: CGFloat) -> (top: CGFloat, bottom: CGFloat) {
        LiveActivityLayout.expandedCornerRadius
    }

    func compactSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.expandedSize(
            baseWidth: baseWidth,
            baseHeight: baseHeight,
            bodyHeight: DragAndDropDropGeometry.tileHeight(isNotchless: false)
        )
    }

    func dynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityCardStyle.size(bodyHeight: DragAndDropDropGeometry.tileHeight(isNotchless: true))
    }

    func dynamicIslandCornerRadius(baseHeight: CGFloat) -> CGFloat {
        LiveActivityLayout.expandedDynamicIslandCornerRadius(baseHeight: baseHeight)
    }

    @MainActor
    func compactView() -> AnyView {
        AnyView(
            DragAndDropCombinedNotchView(
                airDropViewModel: airDropViewModel
            )
        )
    }
}
