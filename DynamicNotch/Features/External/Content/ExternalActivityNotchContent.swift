//
//  ExternalActivityNotchContent.swift
//  DynamicNotch
//

import SwiftUI

/// A live activity sent in from outside: icon and title left of the notch, value and progress ring
/// right of it; expands on tap to the title, detail and a progress bar. With `satellites` set, the
/// right side shows the running count and a segment ring instead, and `items` list under the header.
struct ExternalActivityNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    let payload: ExternalActivityPayload

    var id: String { payload.contentID }
    var priority: Int { payload.priority }
    var strokeColor: Color { payload.tint.opacity(0.3) }
    var isExpandable: Bool { !payload.detail.isEmpty || payload.progress != nil || !payload.items.isEmpty }
    /// With a click action, a click runs it rather than expanding.
    var expandsOnTap: Bool { isExpandable && !payload.hasClickAction }

    var windowLink: (@MainActor () -> Void)? {
        guard payload.hasClickAction else { return nil }
        return { [payload] in ExternalActivityService.performClickAction(of: payload) }
    }

    func compactSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        .init(width: baseWidth + 160, height: baseHeight)
    }

    func dynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        .init(width: baseWidth + 150, height: baseHeight)
    }

    func expandedSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        payload.items.isEmpty
            ? .init(width: baseWidth + 170, height: baseHeight + 70)
            : .init(width: baseWidth + 230, height: baseHeight + 74 + ExternalItemList.height(for: payload.items))
    }

    func expandedDynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        payload.items.isEmpty
            ? .init(width: baseWidth + 250, height: baseHeight + 60)
            : .init(width: baseWidth + 290, height: baseHeight + 64 + ExternalItemList.height(for: payload.items))
    }

    func expandedCornerRadius(baseRadius: CGFloat) -> (top: CGFloat, bottom: CGFloat) {
        (top: 20, bottom: 38)
    }

    func expandedDynamicIslandCornerRadius(baseHeight: CGFloat) -> CGFloat {
        baseHeight * 0.3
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

/// A temporary alert sent in from outside. One row (title left, value right) without a detail;
/// with one, the two-line layout of the battery alerts.
struct ExternalAlertNotchContent: NotchContentProtocol, DynamicIslandCustomizable {
    let payload: ExternalActivityPayload

    var id: String { payload.contentID + ".alert" }
    var strokeColor: Color { payload.tint.opacity(0.3) }
    private var isDetailed: Bool { !payload.detail.isEmpty }

    var windowLink: (@MainActor () -> Void)? {
        guard payload.hasClickAction else { return nil }
        return { [payload] in ExternalActivityService.performClickAction(of: payload) }
    }

    func compactSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        isDetailed
            ? .init(width: baseWidth + 130, height: baseHeight + 75)
            : .init(width: baseWidth + 180, height: baseHeight)
    }

    func dynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        isDetailed
            ? .init(width: baseWidth + 210, height: baseHeight + 65)
            : .init(width: baseWidth + 170, height: baseHeight)
    }

    func compactCornerRadius(baseRadius: CGFloat) -> (top: CGFloat, bottom: CGFloat) {
        isDetailed ? (top: 22, bottom: 40) : (top: baseRadius - 4, bottom: baseRadius)
    }

    func dynamicIslandCornerRadius(baseHeight: CGFloat) -> CGFloat {
        isDetailed ? baseHeight * 0.4 : baseHeight * 0.5
    }

    @MainActor
    func compactView() -> AnyView {
        AnyView(ExternalAlertView(payload: payload))
    }
}
