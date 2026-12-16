//
//  ExternalActivityNotchContent.swift
//  DynamicNotch
//

internal import AppKit
import SwiftUI

/// A live activity sent in from outside, on the shared live activity frame. Compact: the mark left of the
/// camera, the live value (or sub-task dots, or a progress ring) right of it. Expanded: the ear row, then
/// title, subtitle, and rows or a progress bar; the height follows the body, up to 160 pt under a
/// notch. The floating island has no cap, and with an app icon uses Apple's Music arrangement.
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
        ExternalActivityBody.islandSize(payload: payload, baseWidth: baseWidth, baseHeight: baseHeight)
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
        ExternalActivityBody.islandSize(payload: payload, baseWidth: baseWidth, baseHeight: baseHeight)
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

extension ExternalActivityBody {
    /// Expanded size on the floating island: the tile row, or the header row, over the body.
    static func islandSize(payload: ExternalActivityPayload, baseWidth: CGFloat, baseHeight: CGFloat) -> CGSize {
        let body = ExternalActivityBody(payload: payload, baseHeight: baseHeight, isIsland: true)
        if body.usesTile {
            return LiveActivityLayout.expandedDynamicIslandTileSize(bodyHeight: body.height)
        }
        return LiveActivityLayout.expandedDynamicIslandSize(
            baseWidth: baseWidth,
            baseHeight: baseHeight,
            bodyHeight: body.height
        )
    }
}

/// Width of the compact pill on the floating island, measured from what it shows: the mark and the
/// compact value on the left, the value and the progress ring on the right. Sizes are the app's
/// defaults (Agents · Apple spacing on the board): a 22 pt icon, 14 pt semibold text, a 20 pt ring.
/// The pill is at least the default compact width; this only widens it for long values.
enum ExternalActivityCompactMetrics {
    static let markSize: CGFloat = LiveActivityLayout.earArtworkSize
    static let fontSize: CGFloat = 14
    static let ringSize: CGFloat = 20
    static let ringLineWidth: CGFloat = 2.6
    static let itemSpacing: CGFloat = 6
    static let sideGap: CGFloat = 20

    static func textWidth(_ text: String) -> CGFloat {
        guard !text.isEmpty else { return 0 }
        let font = NSFont.monospacedDigitSystemFont(ofSize: fontSize, weight: .semibold)
        return ceil((text as NSString).size(withAttributes: [.font: font]).width) + 2
    }

    /// A ring at the end sits concentric with the pill's rounded end: the same inset on the right as
    /// above and below it (5.5 pt in a 31 pt pill), like the ring in the bubble. Text ends keep 9 pt.
    static func trailingPadding(for payload: ExternalActivityPayload, pillHeight: CGFloat) -> CGFloat {
        guard payload.progress != nil, pillHeight > ringSize else {
            return LiveActivityLayout.Island.compactTrailingPadding
        }
        return (pillHeight - ringSize) / 2
    }

    static func islandWidth(for payload: ExternalActivityPayload, pillHeight: CGFloat) -> CGFloat {
        var leading: CGFloat = (payload.app.isEmpty && payload.icon.isEmpty) ? 0 : markSize
        if !payload.compactValue.isEmpty {
            leading += (leading > 0 ? itemSpacing : 0) + textWidth(payload.compactValue)
        }
        var trailing = textWidth(payload.value)
        if payload.progress != nil {
            trailing += (trailing > 0 ? itemSpacing : 0) + ringSize
        }
        if trailing == 0, !payload.satellites.isEmpty {
            // Dots (5 pt, 3 pt apart) and the running count.
            let dots = CGFloat(min(payload.satellites.count, ExternalSatelliteSummary.maxDots))
            trailing = dots * 5 + max(0, dots - 1) * 3 + itemSpacing + textWidth("9")
        }
        return LiveActivityLayout.Island.compactLeadingPadding + leading + sideGap + trailing
            + trailingPadding(for: payload, pillHeight: pillHeight)
    }
}
