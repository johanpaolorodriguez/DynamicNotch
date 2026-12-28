//
//  DownloadNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/14/26.
//

import SwiftUI

struct DownloadNotchView: NotchCompactView {
    @Environment(\.isNotchlessScreen) private var isNotchlessScreen

    @ObservedObject var downloadViewModel: DownloadViewModel
    @ObservedObject var settings: MediaAndFilesSettingsStore

    var compactLeadingPadding: CGFloat? { isNotchlessScreen ? nil : 14 }
    var compactTrailingPadding: CGFloat? { isNotchlessScreen ? nil : 14 }

    /// Download glyph in the left ear, the same as the expanded view.
    @ViewBuilder
    var compactLeading: some View {
        if download != nil {
            LiveActivityGlyph(systemName: DownloadActivityFormat.glyph, tint: DownloadActivityFormat.tint)
        }
    }

    /// Percent or ring, following the Downloads indicator setting.
    @ViewBuilder
    var compactTrailing: some View {
        if let download {
            switch indicatorStyle {
            case .percent:
                Text(DownloadActivityFormat.percentLabel(download.progress))
                    .foregroundStyle(DownloadActivityFormat.tint)
            case .circle:
                LiveActivityRing(
                    progress: DownloadActivityFormat.clampedProgress(download.progress),
                    tint: DownloadActivityFormat.tint,
                    size: LiveActivityLayout.earGlyphSize,
                    lineWidth: 2.6
                )
            }
        }
    }

    /// The bubble shows the glyph inside the ring, not the file or the percent.
    @ViewBuilder
    var minimal: some View {
        if let download {
            LiveActivityBubbleRing(
                progress: DownloadActivityFormat.clampedProgress(download.progress),
                tint: DownloadActivityFormat.tint
            ) {
                LiveActivityGlyph(systemName: DownloadActivityFormat.glyph, tint: DownloadActivityFormat.tint, size: 13)
            }
        }
    }

    private var download: DownloadModel? {
        downloadViewModel.primaryDownload
    }

    private var indicatorStyle: DownloadProgressIndicatorStyle {
        settings.downloadsProgressIndicatorStyle
    }
}
