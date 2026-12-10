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
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(1)
        }
    }

    var compactTrailing: some View {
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
            if let progress = payload.progress {
                ExternalProgressRing(progress: progress, tint: payload.tint, size: 22, lineWidth: 2.2)
            }
            ExternalActivityIcon(
                payload: payload,
                size: payload.progress == nil ? 20 : 14,
                symbolSize: payload.progress == nil ? 13 : 9,
                cornerRadius: payload.progress == nil ? 10 : 7
            )
        }
    }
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
                    .contentTransition(.numericText())
            }

            if !payload.detail.isEmpty {
                Text(verbatim: payload.detail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.gray.opacity(0.55))
                    .lineLimit(2)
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
