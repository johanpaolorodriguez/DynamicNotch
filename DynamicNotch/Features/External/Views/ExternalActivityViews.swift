//
//  ExternalActivityViews.swift
//  DynamicNotch
//
//  One renderer for every external activity (agents, jobs, captures, alerts), on the shared live
//  activity frame. Ears: the app mark or glyph bare on the left; the live value, or the sub-task dots,
//  on the right. Body: title and subtitle, then rows or a progress bar, and at most one control.
//  Compact and bubble show the same live data, without the title.
//

internal import AppKit
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Ear pieces

/// The leading mark: the sender's app icon or image, or its SF Symbol, drawn bare (no tile behind it).
struct ExternalEarMark: View {
    let payload: ExternalActivityPayload
    var size: CGFloat?

    var body: some View {
        if let appIcon = ExternalAppIcon.image(for: payload.app) {
            Image(nsImage: appIcon)
                .resizable()
                .interpolation(.high)
                .scaleEffect(ExternalAppIcon.isImageFile(payload.app) ? 1 : ExternalAppIcon.macOSIconOpticalScale)
                .frame(width: size ?? LiveActivityLayout.earArtworkSize, height: size ?? LiveActivityLayout.earArtworkSize)
        } else if !payload.icon.isEmpty {
            LiveActivityGlyph(systemName: payload.icon, tint: payload.tint, size: size ?? LiveActivityLayout.earGlyphSize)
        }
    }
}

/// One dot per sub-task (the newest four, in start order) and the running count, or a check or cross
/// once none are left running. The bubble keeps only the dots.
struct ExternalSatelliteSummary: View {
    static let maxDots = 4

    let satellites: [ExternalActivityPayload.Satellite]
    var showsCount = true

    private var running: Int { satellites.filter { $0 == .running }.count }
    private var failed: Bool { satellites.contains(.failed) }

    var body: some View {
        HStack(spacing: 5) {
            HStack(spacing: 3) {
                ForEach(Array(satellites.suffix(Self.maxDots).enumerated()), id: \.offset) { _, satellite in
                    LiveActivityStatusDot(color: satellite.color, size: 5)
                }
            }
            if showsCount {
                if running > 0 {
                    Text(verbatim: "\(running)")
                        .font(LiveActivityFont.ear)
                        .foregroundStyle(ExternalActivityPayload.Satellite.running.color)
                        .contentTransition(.numericText())
                } else {
                    Image(systemName: failed ? "xmark" : "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle((failed ? ExternalActivityPayload.Satellite.failed : .done).color)
                }
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: running)
    }
}

// MARK: - Expanded

/// The expanded activity and the alert card: ear row (mark, live value), then the body.
struct ExternalActivityExpandedView: View {
    @Environment(\.notchBaseSize) private var baseSize
    @Environment(\.isNotchlessScreen) private var isNotchless

    let payload: ExternalActivityPayload
    /// Alerts show a chevron when a click opens something and there is no button to hint at it.
    var isAlert = false

    var body: some View {
        if isNotchless {
            cardBody(ExternalActivityCard(payload: payload))
        } else {
            notchBody(layout: ExternalActivityBody(payload: payload, baseHeight: baseSize.height))
        }
    }

    private func cardBody(_ card: ExternalActivityCard) -> some View {
        LiveActivityCard(
            title: payload.title,
            value: card.value,
            valueColor: payload.tint,
            detail: card.detail,
            bodySpacing: card.bodySpacing
        ) {
            ExternalEarMark(payload: payload, size: LiveActivityCardStyle.iconSize)
        } control: {
            if payload.hasButton {
                button
                    .buttonStyle(LiveActivityCardPillStyle())
            } else if isAlert, payload.hasClickAction {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(LiveActivityCardStyle.secondary)
            }
        } content: {
            if card.bar != nil || !card.rows.isEmpty {
                VStack(spacing: LiveActivityCardStyle.rowsTopSpacing) {
                    if let bar = card.bar {
                        LiveActivityCardBar(
                            progress: bar.progress,
                            tint: payload.tint,
                            label: bar.label,
                            detail: bar.detail,
                            note: bar.note,
                            noteColor: bar.isWarning ? LiveActivityCardStyle.warning : LiveActivityCardStyle.barDetail
                        )
                    }
                    if !card.rows.isEmpty {
                        VStack(spacing: LiveActivityCardStyle.rowSpacing) {
                            ForEach(card.rows) { row in
                                LiveActivityCardRow(color: row.status.color, title: row.title, detail: row.detail) {
                                    ExternalActivityElapsedText(row: row)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func notchBody(layout: ExternalActivityBody) -> some View {
        LiveActivityExpandedLayout {
            ExternalEarMark(payload: payload)
        } trailingEar: {
            earValue
        } content: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center, spacing: 10) {
                    LiveActivityTitleStack(
                        title: payload.title,
                        subtitle: payload.detail.isEmpty ? nil : payload.detail
                    )
                    Spacer(minLength: 8)
                    trailingControl
                }

                if !layout.rows.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(layout.rows) { row in
                            ExternalActivityRowView(row: row)
                        }
                    }
                    .padding(.top, ExternalActivityBody.rowsTopSpacing)
                } else if layout.showsBar, let progress = payload.progress {
                    LiveActivityProgressBar(progress: progress, tint: payload.tint)
                        .padding(.top, ExternalActivityBody.barTopSpacing)
                }
            }
        }
    }

    /// Sub-task dots take the ear; the value then moves into the body. Otherwise the value is the ear.
    @ViewBuilder
    private var earValue: some View {
        if !payload.satellites.isEmpty {
            ExternalSatelliteSummary(satellites: payload.satellites)
        } else if !payload.value.isEmpty {
            Text(verbatim: payload.value)
                .foregroundStyle(payload.tint)
                .contentTransition(.numericText())
        }
    }

    @ViewBuilder
    private var trailingControl: some View {
        if payload.hasButton {
            button
                .buttonStyle(LiveActivityCapsuleButtonStyle(tint: payload.tint))
        } else if !payload.satellites.isEmpty, !payload.value.isEmpty {
            Text(verbatim: payload.value)
                .font(LiveActivityFont.title)
                .monospacedDigit()
                .foregroundStyle(payload.tint)
                .lineLimit(1)
                .contentTransition(.numericText())
        } else if isAlert, payload.hasClickAction {
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(LiveActivityColor.secondary)
        }
    }

    private var button: some View {
        Button {
            ExternalActivityService.perform(run: payload.buttonRun, open: payload.buttonOpen)
        } label: {
            Text(verbatim: payload.button)
        }
    }
}

/// A row on the hardware notch: a running sub-task, or the folded finished one. Dot, name, detail,
/// elapsed time at the right.
struct ExternalActivityRowView: View {
    let row: ExternalActivityBody.Row

    var body: some View {
        HStack(spacing: 9) {
            LiveActivityStatusDot(color: row.status.color)
            Text(verbatim: row.title)
                .font(LiveActivityFont.row)
                .foregroundStyle(LiveActivityColor.primary)
                .lineLimit(1)
                .layoutPriority(1)
            if !row.detail.isEmpty {
                Text(verbatim: row.detail)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(LiveActivityColor.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            ExternalActivityElapsedText(row: row)
                .font(LiveActivityFont.rowDetail)
                .foregroundStyle(LiveActivityColor.secondary)
        }
        .frame(height: ExternalActivityBody.rowHeight)
    }
}

/// A row's elapsed time. A running row ticks once a second.
struct ExternalActivityElapsedText: View {
    let row: ExternalActivityBody.Row

    var body: some View {
        if let since = row.since {
            if row.isRunning {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    label(context.date.timeIntervalSince(since))
                }
            } else if let until = row.until, until.timeIntervalSince(since) >= 1 {
                label(until.timeIntervalSince(since))
            }
        }
    }

    private func label(_ seconds: TimeInterval) -> some View {
        Text(verbatim: ExternalActivityBody.elapsedText(seconds))
    }
}

// MARK: - Compact and bubble

/// Compact on the notch: mark on the left; on the right the sub-task dots, the compact value, the
/// progress ring, or the value, in that order. On the island: the mark and one value, or the ring or
/// dots when there is no value. Bubble: the mark inside the progress ring, or the live data alone.
struct ExternalActivityCompactView: NotchCompactView {
    @Environment(\.isNotchlessScreen) private var isNotchlessScreen
    let payload: ExternalActivityPayload

    @Environment(\.notchBaseSize) private var notchBaseSize

    var compactLeadingPadding: CGFloat? { isNotchlessScreen ? nil : 14 }
    var compactTrailingPadding: CGFloat? {
        guard isNotchlessScreen else { return 14 }
        return ExternalActivityCompactMetrics.trailingPadding(for: payload, pillHeight: notchBaseSize.height)
    }

    var compactLeading: some View {
        ExternalEarMark(payload: payload, size: isNotchlessScreen && !payload.app.isEmpty ? LiveActivityLayout.Island.markSize : nil)
    }

    @ViewBuilder
    var compactTrailing: some View {
        if isNotchlessScreen {
            islandTrailing
        } else {
            notchTrailing
        }
    }

    /// Island pill: one value; the ring, or the sub-task dots, only when there is none.
    @ViewBuilder
    private var islandTrailing: some View {
        let value = ExternalActivityCompactMetrics.islandValue(for: payload)
        if !value.isEmpty {
            Text(verbatim: value)
                .font(LiveActivityFont.pill)
                .foregroundStyle(payload.tint)
                .lineLimit(1)
                .fixedSize()
                .contentTransition(.numericText())
        } else if let progress = payload.progress {
            LiveActivityRing(
                progress: progress,
                tint: payload.tint,
                size: ExternalActivityCompactMetrics.ringSize,
                lineWidth: ExternalActivityCompactMetrics.ringLineWidth,
                trackColor: .white.opacity(0.2),
                strokesInside: true
            )
        } else if !payload.satellites.isEmpty {
            ExternalSatelliteSummary(satellites: payload.satellites)
        }
    }

    @ViewBuilder
    private var notchTrailing: some View {
        if !payload.satellites.isEmpty {
            ExternalSatelliteSummary(satellites: payload.satellites)
        } else if !payload.compactValue.isEmpty {
            compactText(payload.compactValue)
        } else if let progress = payload.progress {
            LiveActivityRing(progress: progress, tint: payload.tint, size: 18, lineWidth: 2.6)
        } else if !payload.value.isEmpty {
            compactText(payload.value)
        }
    }

    @ViewBuilder
    var minimal: some View {
        if let progress = payload.progress {
            LiveActivityBubbleRing(progress: progress, tint: payload.tint) {
                ExternalEarMark(payload: payload, size: LiveActivityBubbleRing<EmptyView>.markSize)
            }
        } else if !payload.satellites.isEmpty {
            ExternalSatelliteSummary(satellites: payload.satellites, showsCount: false)
        } else if !payload.value.isEmpty {
            Text(verbatim: payload.value)
                .font(LiveActivityFont.ear)
                .foregroundStyle(payload.tint)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        } else {
            ExternalEarMark(payload: payload)
        }
    }

    private func compactText(_ text: String) -> some View {
        Text(verbatim: text)
            .font(LiveActivityFont.ear)
            .foregroundStyle(payload.tint)
            .lineLimit(1)
            .contentTransition(.numericText())
    }
}

// MARK: - App icon

/// The sender's app icon when `app` names one (bundle id, name or path), or the image at that path, else nil.
enum ExternalAppIcon {
    /// Compensates for the ~10% transparent padding baked into standard macOS `.icns` app icons
    /// so the visible icon matches adjacent glyphs and rings.
    static let macOSIconOpticalScale: CGFloat = 1.22

    /// An image file (an agent's mark) is drawn as it is, without the app icon's optical scale.
    static func isImageFile(_ app: String) -> Bool {
        guard app.hasPrefix("/") else { return false }
        return UTType(filenameExtension: (app as NSString).pathExtension)?.conforms(to: .image) ?? false
    }

    @MainActor private static var cache: [String: NSImage] = [:]

    @MainActor
    static func image(for app: String) -> NSImage? {
        guard !app.isEmpty else { return nil }
        if let cached = cache[app] { return cached }
        let workspace = NSWorkspace.shared
        let url: URL?
        if isImageFile(app) {
            let image = NSImage(contentsOfFile: app)
            cache[app] = image
            return image
        } else if app.hasPrefix("/") {
            url = URL(fileURLWithPath: app)
        } else if let byID = workspace.urlForApplication(withBundleIdentifier: app) {
            url = byID
        } else {
            url = workspace.runningApplications.first { $0.localizedName?.caseInsensitiveCompare(app) == .orderedSame }?.bundleURL
                ?? workspace.fullPath(forApplication: app).map { URL(fileURLWithPath: $0) }
        }
        guard let url, FileManager.default.fileExists(atPath: url.path) else { return nil }
        let icon = workspace.icon(forFile: url.path)
        cache[app] = icon
        return icon
    }
}
