//
//  SoftwareUpdateNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 7/17/26.
//

import SwiftUI

struct SoftwareUpdateNotchView: NotchCompactView {
    @Environment(\.isNotchlessScreen) private var isNotchlessScreen

    @ObservedObject private var updater = SparkleUpdater.shared

    var compactLeadingPadding: CGFloat? { isNotchlessScreen ? nil : 14 }
    var compactTrailingPadding: CGFloat? { isNotchlessScreen ? nil : 14 }

    /// The bare mark in the left ear, the same as the expanded view.
    var compactLeading: some View {
        LiveActivityGlyph(systemName: SoftwareUpdateMark.symbol, tint: LiveActivityColor.primary, size: 20)
    }

    /// On the island, the new version; on the notch, a download arrow.
    @ViewBuilder
    var compactTrailing: some View {
        if isNotchlessScreen, !updater.latestVersionString.isEmpty {
            Text(verbatim: updater.latestVersionString)
                .foregroundStyle(SoftwareUpdateMark.tint)
        } else {
            LiveActivityGlyph(systemName: "arrow.down.circle.fill", tint: SoftwareUpdateMark.tint, size: 20)
        }
    }

    var minimal: some View {
        LiveActivityGlyph(systemName: "arrow.down.circle.fill", tint: SoftwareUpdateMark.tint, size: 24)
    }
}
