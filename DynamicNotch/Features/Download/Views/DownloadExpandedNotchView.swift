//
//  DownloadExpandedNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/14/26.
//

import SwiftUI

struct DownloadExpandedNotchView: View {
    @ObservedObject var downloadViewModel: DownloadViewModel

    private var primaryDownload: DownloadModel? {
        downloadViewModel.primaryDownload
    }

    var body: some View {
        // Ticks each second so the speed and time left stay current.
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            if let primaryDownload {
                DownloadExpandedNotchContentView(download: primaryDownload)
            }
        }
    }
}

private struct DownloadExpandedNotchContentView: View {
    @Environment(\.isNotchlessScreen) private var isNotchless
    @Environment(\.locale) private var locale

    let download: DownloadModel

    var body: some View {
        if isNotchless {
            card
        } else {
            notchBody
        }
    }

    private var card: some View {
        LiveActivityCard(
            title: locale.dn("notch.downloads.title", fallback: "Downloads"),
            value: DownloadActivityFormat.percentLabel(download.progress),
            valueColor: DownloadActivityFormat.tint
        ) {
            LiveActivityGlyph(systemName: DownloadActivityFormat.glyph, tint: DownloadActivityFormat.tint)
        } content: {
            LiveActivityCardBar(
                progress: DownloadActivityFormat.clampedProgress(download.progress),
                tint: DownloadActivityFormat.tint,
                label: download.displayName,
                detail: DownloadActivityFormat.sizeLabel(for: download, locale: locale) ?? "",
                note: DownloadActivityFormat.timeLeft(for: download, locale: locale) ?? ""
            )
        }
    }

    private var notchBody: some View {
        LiveActivityExpandedLayout {
            LiveActivityGlyph(systemName: DownloadActivityFormat.glyph, tint: DownloadActivityFormat.tint)
        } trailingEar: {
            Text(DownloadActivityFormat.percentLabel(download.progress))
                .foregroundStyle(DownloadActivityFormat.tint)
        } content: {
            VStack(alignment: .leading, spacing: 6) {
                LiveActivityTitleStack(
                    title: download.displayName,
                    subtitle: DownloadActivityFormat.subtitle(for: download, locale: locale)
                )
                LiveActivityProgressBar(
                    progress: DownloadActivityFormat.clampedProgress(download.progress),
                    tint: DownloadActivityFormat.tint
                )
            }
        }
    }
}
