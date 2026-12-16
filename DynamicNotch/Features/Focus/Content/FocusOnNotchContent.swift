//
//  FocusOnNotchContent.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 2/28/26.
//

internal import AppKit
import SwiftUI

struct FocusOnNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    let id = NotchContentRegistry.Focus.active.id
    let settingsViewModel: SettingsViewModel
    let focusModeType: FocusModeType

    var priority: Int { NotchContentRegistry.Focus.active.priority }
    
    var isExpandable: Bool { true }
    
    var appearanceStyle: FocusAppearanceStyle {
        settingsViewModel.connectivity.focusAppearanceStyle
    }
    
    var strokeColor: Color {
        LiveActivityLayout.keyline(focusModeType.tint)
    }
    
    func compactSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        return .init(width: baseWidth + 70, height: baseHeight)
    }
    
    func dynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        return .init(width: baseWidth + 65, height: baseHeight)
    }

    /// Body: mode name and one subtitle line.
    private static let expandedBodyHeight: CGFloat = 40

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
        AnyView(FocusOnNotchView(style: appearanceStyle, focusModeType: focusModeType))
    }

    @MainActor
    func expandedView() -> AnyView {
        AnyView(FocusOnExpandedNotchView(focusModeType: focusModeType))
    }
}
