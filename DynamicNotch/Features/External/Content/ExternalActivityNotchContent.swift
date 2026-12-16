//
//  ExternalActivityNotchContent.swift
//  DynamicNotch
//

internal import AppKit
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
    var supportsMinimalPresentation: Bool { true }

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

    /// Extra height when `detail` spans two lines (explicit newline or natural wrap).
    private func extraDetailHeight(availableWidth: CGFloat) -> CGFloat {
        guard !payload.detail.isEmpty else { return 0 }
        if payload.detail.contains("\n") { return 14 }
        let font = NSFont.systemFont(ofSize: 11, weight: .medium)
        let lineWidth = (payload.detail as NSString).size(withAttributes: [.font: font]).width
        return lineWidth > availableWidth ? 14 : 0
    }

    /// Same shape as the plain card; rows only add height in the middle.
    func expandedSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        let width = baseWidth + 170
        let detailExtra = extraDetailHeight(availableWidth: width - 90)
        return .init(width: width, height: baseHeight + 70 + detailExtra + ExternalItemList.height(for: payload.items))
    }

    func expandedDynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        let width = baseWidth + 250
        let detailExtra = extraDetailHeight(availableWidth: width - 40)
        return .init(width: width, height: baseHeight + 54 + detailExtra + ExternalItemList.height(for: payload.items))
    }

    func expandedCornerRadius(baseRadius: CGFloat) -> (top: CGFloat, bottom: CGFloat) {
        (top: 20, bottom: 38)
    }

    /// Keep the default card's corner radius as rows add height, instead of scaling corners into an oval.
    func expandedDynamicIslandCornerRadius(baseHeight: CGFloat) -> CGFloat {
        min(baseHeight * 0.3, 30)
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
