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

// MARK: - Ear pieces

/// The leading mark: the sender's app icon or its SF Symbol, drawn bare (HIG: no app-icon tile).
struct ExternalEarMark: View {
    let payload: ExternalActivityPayload
    var size: CGFloat?

    var body: some View {
        if let appIcon = ExternalAppIcon.image(for: payload.app) {
            Image(nsImage: appIcon)
                .resizable()
                .interpolation(.high)
                .scaleEffect(ExternalAppIcon.macOSIconOpticalScale)
                .frame(width: size ?? LiveActivityLayout.earArtworkSize, height: size ?? LiveActivityLayout.earArtworkSize)
        } else if !payload.icon.isEmpty {
            LiveActivityGlyph(systemName: payload.icon, tint: payload.tint, size: size ?? LiveActivityLayout.earGlyphSize)
        }
    }
}

/// The 48 pt tile on the floating island: the sender's app icon, or its symbol on a dark tile.
struct ExternalTileMark: View {
    let payload: ExternalActivityPayload

    var body: some View {
        let island = LiveActivityLayout.Island.self
        if let appIcon = ExternalAppIcon.image(for: payload.app) {
            Image(nsImage: appIcon)
                .resizable()
                .interpolation(.high)
                .scaleEffect(ExternalAppIcon.macOSIconOpticalScale)
                .frame(width: island.tileSize, height: island.tileSize)
        } else {
            RoundedRectangle(cornerRadius: island.tileCornerRadius, style: .continuous)
                .fill(Color.white.opacity(0.12))
                .overlay {
                    if !payload.icon.isEmpty {
                        LiveActivityGlyph(systemName: payload.icon, tint: payload.tint, size: 24)
                    }
                }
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
        let layout = ExternalActivityBody(payload: payload, baseHeight: baseSize.height, isIsland: isNotchless)
        if isNotchless {
            if layout.usesTile {
                tileBody(layout: layout)
            } else {
                islandBody(layout: layout)
            }
        } else {
            notchBody(layout: layout)
        }
    }

    /// Floating island with an app icon: Apple's Music arrangement. Icon tile, title and subtitle,
    /// the value (or the one control) in the corner; then the progress bar and the running rows.
    private func tileBody(layout: ExternalActivityBody) -> some View {
        LiveActivityIslandTileLayout {
            ExternalTileMark(payload: payload)
        } title: {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: payload.title)
                    .font(LiveActivityFont.islandTitle)
                    .foregroundStyle(LiveActivityColor.primary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if !payload.detail.isEmpty {
                    Text(verbatim: payload.detail)
                        .font(LiveActivityFont.islandSubtitle)
                        .foregroundStyle(LiveActivityColor.secondary)
                        .lineLimit(1)
                }
            }
        } trailing: {
            if payload.hasButton || (isAlert && payload.hasClickAction && payload.value.isEmpty) {
                trailingControl
                    .frame(maxHeight: .infinity, alignment: .center)
            } else if !payload.value.isEmpty {
                Text(verbatim: payload.value)
                    .font(LiveActivityFont.title)
                    .monospacedDigit()
                    .foregroundStyle(payload.tint)
                    .lineLimit(1)
                    .contentTransition(.numericText())
            } else if !payload.satellites.isEmpty {
                ExternalSatelliteSummary(satellites: payload.satellites)
                    .padding(.top, 6)
            }
        } content: {
            islandBarAndRows(layout: layout, topSpacing: false)
        }
    }

    /// Floating island with an SF Symbol: the ears as a header row, then title, bar and rows.
    private func islandBody(layout: ExternalActivityBody) -> some View {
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
                islandBarAndRows(layout: layout, topSpacing: true)
            }
        }
    }

    @ViewBuilder
    private func islandBarAndRows(layout: ExternalActivityBody, topSpacing: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if layout.showsBar, let progress = payload.progress {
                LiveActivityProgressBar(progress: progress, tint: payload.tint, height: ExternalActivityBody.islandBarHeight)
                    .padding(.top, topSpacing ? ExternalActivityBody.barTopSpacing : 0)
            }
            if !layout.rows.isEmpty {
                VStack(alignment: .leading, spacing: ExternalActivityBody.islandRowSpacing) {
                    ForEach(layout.rows) { row in
                        ExternalActivityRowView(row: row)
                    }
                }
                .padding(.top, (topSpacing || layout.showsBar) ? ExternalActivityBody.islandRowsTopSpacing : 0)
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
            Button {
                ExternalActivityService.perform(run: payload.buttonRun, open: payload.buttonOpen)
            } label: {
                Text(verbatim: payload.button)
            }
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
}

/// A running sub-task, or the folded finished one: dot, name, detail, elapsed time at the right.
/// A running row ticks once a second.
struct ExternalActivityRowView: View {
    @Environment(\.isNotchlessScreen) private var isIsland
    let row: ExternalActivityBody.Row

    var body: some View {
        HStack(spacing: isIsland ? 8 : 9) {
            LiveActivityStatusDot(color: row.status.color, size: isIsland ? 8 : 7)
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
            elapsed
        }
        .frame(height: isIsland ? ExternalActivityBody.islandRowHeight : ExternalActivityBody.rowHeight)
    }

    @ViewBuilder
    private var elapsed: some View {
        if let since = row.since {
            if row.isRunning {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    elapsedLabel(context.date.timeIntervalSince(since))
                }
            } else if let until = row.until, until.timeIntervalSince(since) >= 1 {
                elapsedLabel(until.timeIntervalSince(since))
            }
        }
    }

    private func elapsedLabel(_ seconds: TimeInterval) -> some View {
        Text(verbatim: ExternalActivityBody.elapsedText(seconds))
            .font(LiveActivityFont.rowDetail)
            .foregroundStyle(LiveActivityColor.secondary)
    }
}

// MARK: - Compact and bubble

/// Compact: mark on the left; on the right the sub-task dots, the compact value, the progress ring,
/// or the value, in that order. Bubble: the live data alone.
struct ExternalActivityCompactView: NotchCompactView {
    @Environment(\.isNotchlessScreen) private var isNotchlessScreen
    let payload: ExternalActivityPayload

    var compactLeadingPadding: CGFloat? { isNotchlessScreen ? LiveActivityLayout.Island.compactLeadingPadding : 14 }
    var compactTrailingPadding: CGFloat? {
        guard isNotchlessScreen else { return 14 }
        return ExternalActivityCompactMetrics.trailingPadding(for: payload, pillHeight: notchBaseSize.height)
    }
    @Environment(\.notchBaseSize) private var notchBaseSize

    var compactLeading: some View {
        if isNotchlessScreen {
            HStack(spacing: ExternalActivityCompactMetrics.itemSpacing) {
                ExternalEarMark(payload: payload)
                if !payload.compactValue.isEmpty {
                    islandText(payload.compactValue, color: LiveActivityColor.primary)
                }
            }
        } else {
            ExternalEarMark(payload: payload)
        }
    }

    @ViewBuilder
    var compactTrailing: some View {
        if isNotchlessScreen {
            islandTrailing
        } else {
            notchTrailing
        }
    }

    /// Island pill: the value and the ring; the sub-task dots only when there is neither.
    @ViewBuilder
    private var islandTrailing: some View {
        if !payload.value.isEmpty || payload.progress != nil {
            HStack(spacing: ExternalActivityCompactMetrics.itemSpacing) {
                if !payload.value.isEmpty {
                    islandText(payload.value, color: payload.tint)
                }
                if let progress = payload.progress {
                    LiveActivityRing(
                        progress: progress,
                        tint: payload.tint,
                        size: ExternalActivityCompactMetrics.ringSize,
                        lineWidth: ExternalActivityCompactMetrics.ringLineWidth,
                        trackColor: .white.opacity(0.2),
                        strokesInside: true
                    )
                }
            }
        } else if !payload.satellites.isEmpty {
            ExternalSatelliteSummary(satellites: payload.satellites)
        }
    }

    private func islandText(_ text: String, color: Color) -> some View {
        Text(verbatim: text)
            .font(.system(size: ExternalActivityCompactMetrics.fontSize, weight: .semibold).monospacedDigit())
            .foregroundStyle(color)
            .lineLimit(1)
            .fixedSize()
            .contentTransition(.numericText())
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
        if !payload.satellites.isEmpty {
            ExternalSatelliteSummary(satellites: payload.satellites, showsCount: false)
        } else if let progress = payload.progress {
            // The same ring as in the pill, centred in the bubble.
            LiveActivityRing(
                progress: progress,
                tint: payload.tint,
                size: ExternalActivityCompactMetrics.ringSize,
                lineWidth: ExternalActivityCompactMetrics.ringLineWidth,
                trackColor: .white.opacity(0.2),
                strokesInside: true
            )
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

/// The sender's app icon when `app` names one (bundle id, name or path), else nil.
enum ExternalAppIcon {
    /// Compensates for the ~10% transparent padding baked into standard macOS `.icns` app icons
    /// so the visible icon matches adjacent glyphs and rings.
    static let macOSIconOpticalScale: CGFloat = 1.22

    @MainActor private static var cache: [String: NSImage] = [:]

    @MainActor
    static func image(for app: String) -> NSImage? {
        guard !app.isEmpty else { return nil }
        if let cached = cache[app] { return cached }
        let workspace = NSWorkspace.shared
        let url: URL?
        if app.hasPrefix("/") {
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
