//
//  TrayActiveNotchContent.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/26/26.
//

import SwiftUI

struct TrayActiveNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    let id = NotchContentRegistry.DragAndDrop.trayActive.id
    let fileTrayViewModel: FileTrayViewModel
    let mediaSettings: MediaAndFilesSettingsStore
    
    var priority: Int { NotchContentRegistry.DragAndDrop.trayActive.priority }
    var isExpandable: Bool { true }
    var supportsMinimalPresentation: Bool { true }
    
    var strokeColor: Color { LiveActivityLayout.keyline(.white) }

    /// File tiles are the main element: 94 pt tall with 16 pt corners, concentric with the
    /// island's 30 pt corners at the 14 pt margin.
    static let tileHeight: CGFloat = 94

    func compactSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.compactSize(baseWidth: baseWidth, baseHeight: baseHeight)
    }

    func dynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.compactDynamicIslandSize(baseWidth: baseWidth, baseHeight: baseHeight)
    }

    func expandedSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.expandedSize(baseWidth: baseWidth, baseHeight: baseHeight, bodyHeight: Self.tileHeight)
    }

    func expandedDynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.expandedDynamicIslandSize(baseWidth: baseWidth, baseHeight: baseHeight, bodyHeight: Self.tileHeight)
    }

    func expandedCornerRadius(baseRadius: CGFloat) -> (top: CGFloat, bottom: CGFloat) {
        LiveActivityLayout.expandedCornerRadius
    }

    func expandedDynamicIslandCornerRadius(baseHeight: CGFloat) -> CGFloat {
        LiveActivityLayout.expandedDynamicIslandCornerRadius(baseHeight: baseHeight)
    }

    @MainActor
    func compactView() -> AnyView {
        AnyView(TrayActiveNotchView(fileTrayViewModel: fileTrayViewModel))
    }
    
    @MainActor
    func expandedView() -> AnyView {
        AnyView(
            TrayExpandedActiveNotchView(
                fileTrayViewModel: fileTrayViewModel,
                mediaSettings: mediaSettings
            )
        )
    }
}
