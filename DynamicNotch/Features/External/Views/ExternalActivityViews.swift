//
//  ExternalActivityViews.swift
//  DynamicNotch
//

internal import AppKit
import SwiftUI

/// Icon and title as the leading region, value and progress ring as the trailing one. Beside another
/// activity it shows only the leading region (split) or, in the detached bubble, the ring around the icon.
struct ExternalActivityCompactView: NotchCompactView {
    @Environment(\.isNotchlessScreen) private var isNotchlessScreen
    let payload: ExternalActivityPayload

    private var capItemSize: CGFloat {
        isNotchlessScreen ? 18 : 19
    }

    // Match Apple's Dynamic Island concentric cap inset so leading/trailing gaps
    // match the top/bottom vertical inset around the cap circles.
    var compactLeadingPadding: CGFloat? { isNotchlessScreen ? 5.5 : 14 }
    var compactTrailingPadding: CGFloat? { isNotchlessScreen ? 5.5 : 14 }

    var compactLeading: some View {
        HStack(spacing: 5) {
            ExternalActivityIcon(
                payload: payload,
                size: capItemSize,
                symbolSize: 13,
                cornerRadius: capItemSize / 2
            )
            Text(verbatim: payload.title)
                .font(.system(size: 13, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(titleStyle)
                .lineLimit(1)
        }
    }

    /// When the segment ring replaces the progress ring it no longer carries `tint` (a warning, say),
    /// so the title does.
    private var titleStyle: AnyShapeStyle {
        usesSegmentRing ? AnyShapeStyle(payload.tint.gradient) : AnyShapeStyle(.white.opacity(0.9))
    }

    /// Segments only stand in for progress when the sender gives none: segments cover the started
    /// sub-tasks, not the total, so 6 of 7 started flows would look nearly done out of 16.
    private var usesSegmentRing: Bool { !payload.satellites.isEmpty && payload.progress == nil }

    /// Progress ring for activities with satellites: `tint`, or red once any sub-task has failed.
    private var satelliteProgressTint: Color {
        payload.satellites.contains(.failed) ? ExternalActivityPayload.Satellite.failed.color : payload.tint
    }

    @ViewBuilder
    private func satelliteRing(size: CGFloat, lineWidth: CGFloat) -> some View {
        if let progress = payload.progress {
            ExternalProgressRing(progress: progress, tint: satelliteProgressTint, size: size, lineWidth: lineWidth)
        } else {
            ExternalSegmentRing(satellites: payload.satellites, size: size, lineWidth: lineWidth)
        }
    }

    @ViewBuilder
    var compactTrailing: some View {
        if payload.satellites.isEmpty {
            valueAndProgress
        } else {
            HStack(spacing: 5) {
                ExternalSatelliteCount(satellites: payload.satellites, size: 13)
                satelliteRing(size: capItemSize, lineWidth: isNotchlessScreen ? 2.2 : 2.4)
            }
        }
    }

    private var valueAndProgress: some View {
        HStack(spacing: 5) {
            if !payload.value.isEmpty {
                Text(verbatim: payload.value)
                    .font(.system(size: 13, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(payload.tint.gradient)
                    .lineLimit(1)
                    .contentTransition(.numericText())
            }
            if let progress = payload.progress {
                ExternalProgressRing(
                    progress: progress,
                    tint: payload.tint,
                    size: capItemSize,
                    lineWidth: isNotchlessScreen ? 2.2 : 2.4
                )
            }
        }
    }

    /// The detached bubble: the progress ring around a small icon, or just the icon.
    var minimal: some View {
        ZStack {
            if !payload.satellites.isEmpty {
                satelliteRing(size: 22, lineWidth: 2.2)
            } else if let progress = payload.progress {
                ExternalProgressRing(progress: progress, tint: payload.tint, size: 22, lineWidth: 2.2)
            }
            ExternalActivityIcon(
                payload: payload,
                size: hasMinimalRing ? 14 : 20,
                symbolSize: hasMinimalRing ? 9 : 13,
                cornerRadius: hasMinimalRing ? 7 : 10
            )
        }
    }
}

private extension ExternalActivityCompactView {
    var hasMinimalRing: Bool { payload.progress != nil || !payload.satellites.isEmpty }
}

struct ExternalActivityExpandedView: View {
    @Environment(\.isNotchlessScreen) private var isNotchlessScreen
    let payload: ExternalActivityPayload

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 6) {
                ExternalActivityIcon(
                    payload: payload,
                    size: 20,
                    symbolSize: 14,
                    cornerRadius: 7
                )
                Text(verbatim: payload.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Text(verbatim: payload.value)
                    .font(.system(size: 13, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(payload.tint.gradient)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .contentTransition(.numericText())
            }

            if !payload.detail.isEmpty {
                Text(verbatim: payload.detail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.gray.opacity(0.55))
                    .lineLimit(2)
            }

            if !payload.items.isEmpty {
                ExternalItemList(items: payload.items, header: payload.header)
            }

            if let progress = payload.progress {
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(.white.opacity(0.2))
                        Capsule(style: .continuous)
                            .fill(payload.tint.gradient)
                            .frame(width: geometry.size.width * progress)
                    }
                }
                .frame(height: 7)
                .animation(.spring(response: 0.48, dampingFraction: 0.76), value: progress)
            }

        }
        .padding(.top, isNotchlessScreen ? 0 : 28)
        .padding(.horizontal, isNotchlessScreen ? 20 : 45)
        .frame(maxHeight: .infinity, alignment: isNotchlessScreen ? .center : .top)
    }
}

struct ExternalAlertView: View {
    @Environment(\.notchScale) private var scale
    @Environment(\.isNotchlessScreen) private var isNotchlessScreen
    let payload: ExternalActivityPayload

    var body: some View {
        if payload.detail.isEmpty {
            HStack {
                Text(verbatim: payload.title)
                    .font(.system(size: 14))
                    .foregroundColor(.white)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Text(verbatim: payload.value)
                    .font(.system(size: 14))
                    .foregroundStyle(payload.tint.gradient)
                    .lineLimit(1)
            }
            .padding(.horizontal, isNotchlessScreen ? 10.scaled(by: scale) : 16.scaled(by: scale))
        } else {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(verbatim: payload.title)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                        if !payload.value.isEmpty {
                            Text(verbatim: payload.value)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(payload.tint)
                        }
                    }
                    Text(verbatim: payload.detail)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.gray.opacity(0.55))
                        .lineLimit(2)
                }
                .padding(.top, isNotchlessScreen ? 10 : 0)

                Spacer(minLength: 0)

                if let appIcon = ExternalActivityIcon.appIcon(for: payload.app) {
                    Image(nsImage: appIcon)
                        .resizable()
                        .interpolation(.high)
                        .scaleEffect(ExternalActivityIcon.macOSIconOpticalScale)
                        .frame(width: 44, height: 44)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(.white.opacity(0.14), lineWidth: 0.5)
                        }
                } else if !payload.icon.isEmpty {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(payload.tint.opacity(0.2))
                            .frame(width: 44, height: 44)
                        Image(systemName: payload.icon)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(payload.tint.gradient)
                    }
                }
            }
            .padding(.top, isNotchlessScreen ? 0 : 30)
            .padding(.horizontal, isNotchlessScreen ? 22 : 42)
        }
    }
}

/// The running count; a checkmark (or cross, if any failed) once none are left running.
struct ExternalSatelliteCount: View {
    let satellites: [ExternalActivityPayload.Satellite]
    let size: CGFloat

    private var running: Int { satellites.filter { $0 == .running }.count }

    var body: some View {
        Group {
            if running > 0 {
                Text(verbatim: "\(running)")
                    .font(.system(size: size, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(ExternalActivityPayload.Satellite.running.color.gradient)
                    .contentTransition(.numericText())
            } else {
                let failed = satellites.contains(.failed)
                Image(systemName: failed ? "xmark" : "checkmark")
                    .font(.system(size: size - 2, weight: .bold))
                    .foregroundStyle((failed ? ExternalActivityPayload.Satellite.failed : .done).color.gradient)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: running)
    }
}

/// A ring split into one segment per satellite, clockwise from 12 o'clock in start order, coloured by
/// state. Segments keep their slot as their state changes; running ones pulse.
struct ExternalSegmentRing: View {
    let satellites: [ExternalActivityPayload.Satellite]
    let size: CGFloat
    let lineWidth: CGFloat

    @State private var pulsing = false

    /// Gap between segments, as a share of the circle.
    private var gap: CGFloat {
        satellites.count < 2 ? 0 : min(0.05, 0.3 / CGFloat(satellites.count))
    }

    var body: some View {
        let count = max(satellites.count, 1)
        let share = 1 / CGFloat(count)
        ZStack {
            ForEach(Array(satellites.enumerated()), id: \.offset) { index, satellite in
                Circle()
                    .inset(by: lineWidth / 2)
                    .trim(from: CGFloat(index) * share + gap / 2, to: CGFloat(index + 1) * share - gap / 2)
                    .stroke(satellite.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                    .opacity(satellite == .running && pulsing ? 0.45 : 1)
            }
        }
        .rotationEffect(.degrees(-90))
        .frame(width: size, height: size)
        .animation(.easeInOut(duration: 0.3), value: satellites)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                pulsing = true
            }
        }
    }
}

/// The expanded rows: a status, the title and latest step, the kind and the time since it started.
struct ExternalItemList: View {
    static let maxRows = 4
    static let rowHeight: CGFloat = 34
    static let headerHeight: CGFloat = 22

    let items: [ExternalActivityPayload.Item]
    var header: String = ""

    /// Height the list adds to the expanded notch, including the stack spacing above it.
    static func height(for items: [ExternalActivityPayload.Item]) -> CGFloat {
        guard !items.isEmpty else { return 0 }
        let rows = min(items.count, maxRows)
        return 8 + headerHeight + CGFloat(rows) * rowHeight
    }

    /// Running rows first, then the most recent finished ones, so the live work is never in "+N more".
    private var shownItems: [ExternalActivityPayload.Item] {
        let running = items.filter { $0.status == .running }
        let finished = items.filter { $0.status != .running }.reversed()
        return Array((running + finished).prefix(Self.maxRows))
    }

    private var running: Int { items.filter { $0.status == .running }.count }
    private var done: Int { items.filter { $0.status == .done }.count }
    private var failed: Int { items.filter { $0.status == .failed }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Text(verbatim: header.isEmpty ? "SUBAGENTS" : header.uppercased())
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(.gray.opacity(0.8))
                Spacer(minLength: 8)
                count(running, "running", .running)
                count(done, "done", .done)
                count(failed, "failed", .failed)
            }
            .frame(height: Self.headerHeight)

            ForEach(shownItems) { item in
                ExternalItemRow(item: item)
                    .frame(height: Self.rowHeight)
            }

        }
    }

    @ViewBuilder
    private func count(_ value: Int, _ label: String, _ state: ExternalActivityPayload.Satellite) -> some View {
        if value > 0 {
            HStack(spacing: 4) {
                Circle().fill(state.color).frame(width: 6, height: 6)
                Text(verbatim: "\(value) \(label)")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.72))
            }
        }
    }
}

struct ExternalItemRow: View {
    let item: ExternalActivityPayload.Item

    private var isRunning: Bool { item.status == .running }

    var body: some View {
        HStack(spacing: 9) {
            status
                .frame(width: 14, height: 14)

            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: item.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(isRunning ? 1 : 0.65))
                    .lineLimit(1)
                if !item.detail.isEmpty {
                    Text(verbatim: item.detail)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.gray.opacity(isRunning ? 0.75 : 0.5))
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 6)

            if !item.kind.isEmpty {
                Text(verbatim: item.kind)
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.65))
                    .lineLimit(1)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1.5)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
            }

            if let since = item.since {
                if isRunning {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        elapsed(context.date.timeIntervalSince(since))
                    }
                } else {
                    elapsed(item.until.map { $0.timeIntervalSince(since) })
                }
            }
        }
    }

    @ViewBuilder
    private var status: some View {
        switch item.status {
        case .running:
            ZStack {
                Circle().fill(item.status.color.opacity(0.22))
                Circle().fill(item.status.color).frame(width: 6, height: 6)
            }
        case .done, .failed:
            ZStack {
                Circle().fill(item.status.color)
                Image(systemName: item.status == .done ? "checkmark" : "xmark")
                    .font(.system(size: 7.5, weight: .heavy))
                    .foregroundStyle(.black)
            }
        }
    }

    /// m:ss, live while running; a finished row shows its duration, or nothing without `until`.
    @ViewBuilder
    private func elapsed(_ seconds: TimeInterval?) -> some View {
        if let seconds, seconds >= 1 || isRunning {
            let total = max(0, Int(seconds))
            Text(verbatim: total >= 3600
                 ? String(format: "%d:%02d:%02d", total / 3600, total / 60 % 60, total % 60)
                 : String(format: "%d:%02d", total / 60, total % 60))
                .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(isRunning ? 0.75 : 0.45))
        }
    }
}

struct ExternalProgressRing: View {
    let progress: Double
    let tint: Color
    let size: CGFloat
    let lineWidth: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(tint.opacity(0.3), lineWidth: lineWidth)
            Circle()
                .inset(by: lineWidth / 2)
                .trim(from: 0, to: progress)
                .stroke(tint.gradient, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: size, height: size)
        .animation(.spring(response: 0.48, dampingFraction: 0.76), value: progress)
    }
}

/// The sender's app icon when `app` names one, else its SF Symbol, else nothing.
struct ExternalActivityIcon: View {
    /// Compensates for the ~10% transparent padding baked into standard macOS `.icns` app icons
    /// so the visible icon matches adjacent glyphs and concentric rings.
    static let macOSIconOpticalScale: CGFloat = 1.22

    let payload: ExternalActivityPayload
    let size: CGFloat
    let symbolSize: CGFloat
    let cornerRadius: CGFloat

    init(
        payload: ExternalActivityPayload,
        size: CGFloat,
        symbolSize: CGFloat,
        cornerRadius: CGFloat? = nil
    ) {
        self.payload = payload
        self.size = size
        self.symbolSize = symbolSize
        self.cornerRadius = cornerRadius ?? (size * 0.25)
    }

    var body: some View {
        if let appIcon = Self.appIcon(for: payload.app) {
            Image(nsImage: appIcon)
                .resizable()
                .interpolation(.high)
                .scaleEffect(Self.macOSIconOpticalScale)
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(.white.opacity(0.14), lineWidth: 0.5)
                }
        } else if !payload.icon.isEmpty {
            Image(systemName: payload.icon)
                .font(.system(size: symbolSize, weight: .semibold))
                .foregroundStyle(payload.tint.gradient)
                .frame(width: size, height: size)
        }
    }

    @MainActor private static var cache: [String: NSImage] = [:]

    /// Icon of the app named by a bundle id, an app name, or a path to the .app.
    @MainActor
    static func appIcon(for app: String) -> NSImage? {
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
