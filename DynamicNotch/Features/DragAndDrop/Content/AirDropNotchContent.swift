//
//  AirDropNotch.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 3/24/26.
//

import SwiftUI

enum AirDropEvent: Equatable {
    case dragStarted
    case dragEnded
    case dropped
}

struct AirDropNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    let id = NotchContentRegistry.DragAndDrop.airDrop.id

    let airDropViewModel: AirDropNotchViewModel
    let settingsViewModel: SettingsViewModel

    var priority: Int { NotchContentRegistry.DragAndDrop.airDrop.priority }

    var strokeColor: Color {
        LiveActivityLayout.keyline(DragAndDropTarget.airDrop.color)
    }

    /// The drop frame is the shared 380 pt expanded frame, with the drop tiles as its body.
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
            AirDropNotchView(
                airDropViewModel: airDropViewModel
            )
        )
    }
}
