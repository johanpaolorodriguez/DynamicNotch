//
//  WorkspacePlaybackSourceOpener.swift
//  DynamicNotch
//

internal import AppKit
import Foundation

@MainActor
protocol PlaybackSourceOpening: Sendable {
    func openPlaybackSource(_ source: NowPlayingPlaybackSource)
}

@MainActor
final class WorkspacePlaybackSourceOpener: PlaybackSourceOpening {
    func openPlaybackSource(_ source: NowPlayingPlaybackSource) {
        if let bundleIdentifier = source.preferredBundleIdentifier {
            if ApplicationActivator.shared.openOrActivate(bundleIdentifier: bundleIdentifier) {
                return
            }
        }

        if let processIdentifier = source.validProcessIdentifier,
           let application = NSRunningApplication(processIdentifier: pid_t(processIdentifier)) {
            ApplicationActivator.shared.openOrActivate(application: application)
        }
    }
}

@MainActor
protocol PlaybackSourceIconProviding: Sendable {
    func icon(for source: NowPlayingPlaybackSource) -> NSImage?
}

@MainActor
final class WorkspacePlaybackSourceIconProvider: PlaybackSourceIconProviding {
    private var cachedIconsByBundleIdentifier: [String: NSImage] = [:]

    func icon(for source: NowPlayingPlaybackSource) -> NSImage? {
        if let bundleIdentifier = source.preferredBundleIdentifier {
            if let cachedIcon = cachedIconsByBundleIdentifier[bundleIdentifier] {
                return cachedIcon
            }

            if let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
                let icon = NSWorkspace.shared.icon(forFile: appURL.path)
                cachedIconsByBundleIdentifier[bundleIdentifier] = icon
                return icon
            }
        }

        if let processIdentifier = source.validProcessIdentifier,
           let application = NSRunningApplication(processIdentifier: pid_t(processIdentifier)),
           let icon = application.icon {
            if let bundleIdentifier = source.preferredBundleIdentifier {
                cachedIconsByBundleIdentifier[bundleIdentifier] = icon
            }
            return icon
        }

        return nil
    }
}
