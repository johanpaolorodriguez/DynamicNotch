//
//  FocusOffNotchContent.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/14/26.
//

internal import AppKit
import SwiftUI

struct FocusOffNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    let id = NotchContentRegistry.Focus.inactive.id
    var priority: Int { NotchContentRegistry.Focus.inactive.priority }

    let settingsViewModel: SettingsViewModel
    let focusModeType: FocusModeType
    var appearanceStyle: FocusAppearanceStyle { settingsViewModel.connectivity.focusAppearanceStyle }
    var isExpandable: Bool { true }

    var strokeColor: Color {
        LiveActivityLayout.keyline(focusModeType.tint)
    }

    var windowLink: (@MainActor () -> Void)? {
        return {
            Self.openFocusSettings()
        }
    }

    func compactSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        return .init(width: baseWidth + 70, height: baseHeight)
    }
    
    func dynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        return .init(width: baseWidth + 70, height: baseHeight)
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
        AnyView(FocusOffNotchView(style: appearanceStyle, focusModeType: focusModeType))
    }

    @MainActor
    func expandedView() -> AnyView {
        AnyView(FocusOffExpandedNotchView(focusModeType: focusModeType))
    }

    @MainActor
    private static func openFocusSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.notifications") {
            NSWorkspace.shared.open(url)
        }
    }
}
