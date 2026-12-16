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

    var body: some View {
        if let appIcon = ExternalAppIcon.image(for: payload.app) {
            Image(nsImage: appIcon)
                .resizable()
                .interpolation(.high)
                .scaleEffect(ExternalAppIcon.macOSIconOpticalScale)
                .frame(width: LiveActivityLayout.earArtworkSize, height: LiveActivityLayout.earArtworkSize)
        } else if !payload.icon.isEmpty {
            LiveActivityGlyph(systemName: payload.icon, tint: payload.tint)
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

    let payload: ExternalActivityPayload
    /// Alerts show a chevron when a click opens something and there is no button to hint at it.
    var isAlert = false

    var body: some View {
        let layout = ExternalActivityBody(payload: payload, baseHeight: baseSize.height)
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
    let row: ExternalActivityBody.Row

    var body: some View {
        HStack(spacing: 9) {
            LiveActivityStatusDot(color: row.status.color, size: 7)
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
        .frame(height: ExternalActivityBody.rowHeight)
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

    var compactLeadingPadding: CGFloat? { isNotchlessScreen ? 9 : 14 }
    var compactTrailingPadding: CGFloat? { isNotchlessScreen ? 9 : 14 }

    var compactLeading: some View {
        ExternalEarMark(payload: payload)
    }

    @ViewBuilder
    var compactTrailing: some View {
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
            LiveActivityRing(progress: progress, tint: payload.tint, size: 26, lineWidth: 3)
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
