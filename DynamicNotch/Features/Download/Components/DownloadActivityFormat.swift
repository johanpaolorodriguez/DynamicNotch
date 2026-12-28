//
//  DownloadActivityFormat.swift
//  DynamicNotch
//
//  Shared text and colour for the Downloads live activity: the ears, the subtitle and the bubble.
//  Each part of the subtitle is shown only when the model has the data for it.
//

import Foundation
import SwiftUI

enum DownloadActivityFormat {
    static let tint = Color.accentColor
    static let glyph = "arrow.down.doc"

    private static let byteCountFormatter: ByteCountFormatter = {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.includesUnit = true
        formatter.isAdaptive = true
        return formatter
    }()

    static func clampedProgress(_ progress: Double) -> Double {
        min(max(progress, 0), 1)
    }

    static func percentLabel(_ progress: Double) -> String {
        "\(Int((clampedProgress(progress) * 100).rounded()))%"
    }

    /// "7.7 MB of 12.8 MB · 1.3 MB/s · 4 s left", dropping any part the model cannot fill in.
    static func subtitle(for download: DownloadModel, locale: Locale) -> String? {
        let parts = [sizeLabel(for: download, locale: locale), rateLabel(for: download, locale: locale)].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// "7.7 MB of 12.8 MB", or only the downloaded size while the total is unknown.
    static func sizeLabel(for download: DownloadModel, locale: Locale) -> String? {
        if download.estimatedTotalByteCount > 0 {
            return locale.dnFormat(
                "notch.downloads.bytesOf",
                fallback: "%@ of %@",
                format(bytes: download.byteCount),
                format(bytes: download.estimatedTotalByteCount)
            )
        }
        return download.byteCount > 0 ? format(bytes: download.byteCount) : nil
    }

    /// "1.3 MB/s · 4 s left".
    static func rateLabel(for download: DownloadModel, locale: Locale) -> String? {
        var parts: [String] = []
        if download.bytesPerSecond > 0 {
            parts.append("\(format(bytes: download.bytesPerSecond))/s")
        }
        if let timeLeft = timeLeft(for: download, locale: locale) {
            parts.append(timeLeft)
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// Time left from the bytes still to come at the current speed. Nil without a known total or speed.
    static func timeLeft(for download: DownloadModel, locale: Locale) -> String? {
        guard download.bytesPerSecond > 0,
              download.estimatedTotalByteCount > download.byteCount else {
            return nil
        }

        let remainingBytes = Double(download.estimatedTotalByteCount - download.byteCount)
        let seconds = Int((remainingBytes / Double(download.bytesPerSecond)).rounded(.up))

        if seconds < 60 {
            return locale.dnFormat("notch.downloads.secondsLeft", fallback: "%d s left", seconds)
        }

        let minutes = Int((Double(seconds) / 60).rounded(.up))
        return locale.dnFormat("notch.downloads.minutesLeft", fallback: "%d min left", minutes)
    }

    static func format(bytes: Int64) -> String {
        byteCountFormatter.string(fromByteCount: bytes)
    }
}
