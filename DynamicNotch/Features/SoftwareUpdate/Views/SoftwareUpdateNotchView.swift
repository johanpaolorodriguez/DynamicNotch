//
//  SoftwareUpdateNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 7/17/26.
//

import SwiftUI

struct SoftwareUpdateNotchView: NotchCompactView {
    @Environment(\.isNotchlessScreen) private var isNotchlessScreen

    var compactLeadingPadding: CGFloat? { isNotchlessScreen ? 9 : 14 }
    var compactTrailingPadding: CGFloat? { isNotchlessScreen ? 9 : 14 }

    /// The bare mark in the left ear, the same as the expanded view.
    var compactLeading: some View {
        LiveActivityGlyph(systemName: SoftwareUpdateMark.symbol, tint: LiveActivityColor.primary, size: 20)
    }

    var compactTrailing: some View {
        LiveActivityGlyph(systemName: "arrow.down.circle.fill", tint: SoftwareUpdateMark.tint, size: 20)
    }

    var minimal: some View {
        LiveActivityGlyph(systemName: "arrow.down.circle.fill", tint: SoftwareUpdateMark.tint, size: 24)
    }
}
