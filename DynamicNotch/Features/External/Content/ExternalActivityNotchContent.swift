//
//  ExternalActivityNotchContent.swift
//  DynamicNotch
//

internal import AppKit
import SwiftUI

/// A live activity sent in from outside, on the shared live activity frame. Compact: the mark left of the
/// camera, the live value (or sub-task dots, or a progress ring) right of it. Expanded: the ear row, then
/// title, subtitle, and rows or a progress bar; the height follows the body, up to 160 pt.
struct ExternalActivityNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    let payload: ExternalActivityPayload

    var id: String { payload.contentID }
    var priority: Int { payload.priority }
    var strokeColor: Color { LiveActivityLayout.keyline(payload.tint) }
    var isExpandable: Bool { !payload.detail.isEmpty || payload.progress != nil || !payload.items.isEmpty }
    /// With a click action, a click runs it rather than expanding.
    var expandsOnTap: Bool { isExpandable && !payload.hasClickAction }
    var supportsMinimalPresentation: Bool { true }

    var windowLink: (@MainActor () -> Void)? {
        guard payload.hasClickAction else { return nil }
        return { [payload] in ExternalActivityService.performClickAction(of: payload) }
    }

    func compactSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.compactSize(baseWidth: baseWidth, baseHeight: baseHeight)
    }

    func dynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.compactDynamicIslandSize(baseWidth: baseWidth, baseHeight: baseHeight)
    }

    func expandedSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.expandedSize(
            baseWidth: baseWidth,
            baseHeight: baseHeight,
            bodyHeight: ExternalActivityBody(payload: payload, baseHeight: baseHeight).height
        )
    }

    func expandedDynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.expandedDynamicIslandSize(
            baseWidth: baseWidth,
            baseHeight: baseHeight,
            bodyHeight: ExternalActivityBody(payload: payload, baseHeight: baseHeight).height
        )
    }

    func expandedCornerRadius(baseRadius: CGFloat) -> (top: CGFloat, bottom: CGFloat) {
        LiveActivityLayout.expandedCornerRadius
    }

    func expandedDynamicIslandCornerRadius(baseHeight: CGFloat) -> CGFloat {
        LiveActivityLayout.expandedDynamicIslandCornerRadius(baseHeight: baseHeight)
    }

    @MainActor
    func compactView() -> AnyView {
        AnyView(ExternalActivityCompactView(payload: payload))
    }

    @MainActor
    func expandedView() -> AnyView {
        AnyView(ExternalActivityExpandedView(payload: payload))
    }
}

/// A temporary alert sent in from outside. It shows the same card as an expanded activity (the frame
/// is the HIG expanded one) for its duration, then leaves. Alerts never become bubbles.
struct ExternalAlertNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    let payload: ExternalActivityPayload

    var id: String { payload.contentID + ".alert" }
    var strokeColor: Color { LiveActivityLayout.keyline(payload.tint) }

    var windowLink: (@MainActor () -> Void)? {
        guard payload.hasClickAction else { return nil }
        return { [payload] in ExternalActivityService.performClickAction(of: payload) }
    }

    func compactSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.expandedSize(
            baseWidth: baseWidth,
            baseHeight: baseHeight,
            bodyHeight: ExternalActivityBody(payload: payload, baseHeight: baseHeight).height
        )
    }

    func dynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.expandedDynamicIslandSize(
            baseWidth: baseWidth,
            baseHeight: baseHeight,
            bodyHeight: ExternalActivityBody(payload: payload, baseHeight: baseHeight).height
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
        AnyView(ExternalActivityExpandedView(payload: payload, isAlert: true))
    }
}
