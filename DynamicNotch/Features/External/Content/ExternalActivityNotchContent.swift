//
//  ExternalActivityNotchContent.swift
//  DynamicNotch
//

internal import AppKit
import SwiftUI

/// A live activity sent in from outside, on the shared live activity frame. Compact: the mark left of the
/// camera, the live value (or sub-task dots, or a progress ring) right of it. Expanded: the ear row, then
/// title, subtitle, and rows or a progress bar; the height follows the body, up to 160 pt under a
/// notch. The floating island draws an `ExternalActivityCard` instead, with no cap.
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
        LiveActivityLayout.compactDynamicIslandSize(
            baseWidth: baseWidth,
            baseHeight: baseHeight,
            contentWidth: ExternalActivityCompactMetrics.islandWidth(for: payload, pillHeight: baseHeight)
        )
    }

    func expandedSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        LiveActivityLayout.expandedSize(
            baseWidth: baseWidth,
            baseHeight: baseHeight,
            bodyHeight: ExternalActivityBody(payload: payload, baseHeight: baseHeight).height
        )
    }

    func expandedDynamicIslandSize(baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        ExternalActivityCard(payload: payload).size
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
        ExternalActivityCard(payload: payload).size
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

/// The compact pill on the floating island: the mark on the left and one value on the right (or the
/// progress ring or sub-task dots when there is no value). The pill is at least the default compact
/// width; this only widens it for long values.
enum ExternalActivityCompactMetrics {
    static let ringSize: CGFloat = 20
    static let ringLineWidth: CGFloat = 2.6
    static let itemSpacing: CGFloat = 6
    static let sideGap: CGFloat = 20

    /// The one value the pill shows.
    static func islandValue(for payload: ExternalActivityPayload) -> String {
        payload.compactValue.isEmpty ? payload.value : payload.compactValue
    }

    /// Measures `LiveActivityFont.pill`.
    static func textWidth(_ text: String) -> CGFloat {
        guard !text.isEmpty else { return 0 }
        let font = NSFont.monospacedDigitSystemFont(ofSize: 14, weight: .medium)
        return ceil((text as NSString).size(withAttributes: [.font: font]).width) + 2
    }

    /// A ring at the end sits concentric with the pill's rounded end: the same inset on the right as
    /// above and below it.
    static func trailingPadding(for payload: ExternalActivityPayload, pillHeight: CGFloat) -> CGFloat {
        guard islandValue(for: payload).isEmpty, payload.progress != nil, pillHeight > ringSize else {
            return LiveActivityLayout.Island.compactTrailingPadding
        }
        return (pillHeight - ringSize) / 2
    }

    static func islandWidth(for payload: ExternalActivityPayload, pillHeight: CGFloat) -> CGFloat {
        let leading: CGFloat = (payload.app.isEmpty && payload.icon.isEmpty) ? 0 : LiveActivityLayout.Island.markSize
        var trailing = textWidth(islandValue(for: payload))
        if trailing == 0, payload.progress != nil {
            trailing = ringSize
        } else if trailing == 0, !payload.satellites.isEmpty {
            // Dots (5 pt, 3 pt apart) and the running count.
            let dots = CGFloat(min(payload.satellites.count, ExternalSatelliteSummary.maxDots))
            trailing = dots * 5 + max(0, dots - 1) * 3 + itemSpacing + textWidth("9")
        }
        return LiveActivityLayout.Island.compactLeadingPadding + leading + sideGap + trailing
            + trailingPadding(for: payload, pillHeight: pillHeight)
    }
}
