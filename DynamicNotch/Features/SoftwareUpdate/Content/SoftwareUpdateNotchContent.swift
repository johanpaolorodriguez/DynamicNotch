//
//  SoftwareUpdateNotchContent.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 7/17/26.
//

import SwiftUI

struct SoftwareUpdateNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    let id = NotchContentRegistry.SoftwareUpdate.update.id
    let settingsViewModel: SettingsViewModel?
    
    var priority: Int { NotchContentRegistry.SoftwareUpdate.update.priority }
    var isExpandable: Bool { true }
    var supportsMinimalPresentation: Bool { true }
    var strokeColor: Color { LiveActivityLayout.keyline(SoftwareUpdateMark.tint) }

    init(settingsViewModel: SettingsViewModel? = nil) {
        self.settingsViewModel = settingsViewModel
    }

    /// Body: the title and version beside the Install capsule.
    private static let expandedBodyHeight: CGFloat = 40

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
    
    var windowLink: (@MainActor () -> Void)? {
        return {
            SettingsWindowController.shared.showWindow()
            NotificationCenter.default.post(
                name: NSNotification.Name("SelectSettingsSubPage"),
                object: SettingsSubPage.softwareUpdate
            )
        }
    }
    
    @MainActor
    func compactView() -> AnyView {
        AnyView(SoftwareUpdateNotchView())
    }
    
    @MainActor
    func expandedView() -> AnyView {
        AnyView(SoftwareUpdateExpandedNotchView())
    }
}
