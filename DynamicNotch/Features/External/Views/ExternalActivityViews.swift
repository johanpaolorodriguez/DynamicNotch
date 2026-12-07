//
//  ExternalActivityViews.swift
//  DynamicNotch
//

internal import AppKit
import SwiftUI

struct ExternalActivityCompactView: View {
    @Environment(\.notchScale) private var scale
    @Environment(\.isNotchlessScreen) private var isNotchlessScreen
    let payload: ExternalActivityPayload

    var body: some View {
        HStack {
            HStack(spacing: 6) {
                ExternalActivityIcon(payload: payload, size: isNotchlessScreen ? 16 : 18, symbolSize: 13)
                Text(verbatim: payload.title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            HStack(spacing: 6) {
                if !payload.value.isEmpty {
                    Text(verbatim: payload.value)
                        .font(.system(size: 14, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(payload.tint.gradient)
                        .lineLimit(1)
                        .contentTransition(.numericText())
                }
                if let progress = payload.progress {
                    ExternalProgressRing(
                        progress: progress,
                        tint: payload.tint,
                        size: isNotchlessScreen ? 16 : 18,
                        lineWidth: isNotchlessScreen ? 2.2 : 2.4
                    )
                }
            }
        }
        .padding(.leading, isNotchlessScreen ? 9.scaled(by: scale) : 15.scaled(by: scale))
        .padding(.trailing, isNotchlessScreen ? 7.scaled(by: scale) : 15.scaled(by: scale))
    }
}

struct ExternalActivityExpandedView: View {
    @Environment(\.isNotchlessScreen) private var isNotchlessScreen
    let payload: ExternalActivityPayload

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                ExternalActivityIcon(payload: payload, size: 18, symbolSize: 14)
                    .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 5 }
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
        .padding(.top, isNotchlessScreen ? 0 : 30)
        .padding(.horizontal, isNotchlessScreen ? 25 : 45)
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
            .padding(.leading, isNotchlessScreen ? 7.scaled(by: scale) : 16.scaled(by: scale))
            .padding(.trailing, isNotchlessScreen ? 6.scaled(by: scale) : 16.scaled(by: scale))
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
                        .frame(width: 45, height: 45)
                } else if !payload.icon.isEmpty {
                    ZStack {
                        RoundedRectangle(cornerRadius: 30)
                            .fill(payload.tint.opacity(0.2))
                            .frame(width: 45, height: 45)
                        Image(systemName: payload.icon)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(payload.tint.gradient)
                    }
                }
            }
            .padding(.top, isNotchlessScreen ? 0 : 30)
            .padding(.leading, isNotchlessScreen ? 25 : 45)
            .padding(.trailing, isNotchlessScreen ? 15 : 40)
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
                .stroke(tint.opacity(0.3), lineWidth: lineWidth)
            Circle()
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
    let payload: ExternalActivityPayload
    let size: CGFloat
    let symbolSize: CGFloat

    var body: some View {
        if let appIcon = Self.appIcon(for: payload.app) {
            Image(nsImage: appIcon)
                .resizable()
                .frame(width: size, height: size)
        } else if !payload.icon.isEmpty {
            Image(systemName: payload.icon)
                .font(.system(size: symbolSize, weight: .semibold))
                .foregroundStyle(payload.tint.gradient)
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
