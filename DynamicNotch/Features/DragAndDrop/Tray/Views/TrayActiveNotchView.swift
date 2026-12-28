//
//  TrayActiveNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/26/26.
//

import SwiftUI

struct TrayActiveNotchView: NotchCompactView {
    @Environment(\.isNotchlessScreen) private var isNotchlessScreen
    @Environment(\.locale) private var locale
    @ObservedObject var fileTrayViewModel: FileTrayViewModel

    var compactLeadingPadding: CGFloat? { isNotchlessScreen ? nil : 14 }
    var compactTrailingPadding: CGFloat? { isNotchlessScreen ? nil : 14 }

    /// Same placement as the expanded ears: tray glyph left, item count right.
    var compactLeading: some View {
        LiveActivityGlyph(systemName: "tray.full.fill", tint: LiveActivityColor.primary)
    }

    var compactTrailing: some View {
        if isNotchlessScreen {
            Text(verbatim: locale.dnFormat("notch.dragDrop.files", fallback: "%d files", fileTrayViewModel.count))
                .foregroundStyle(LiveActivityColor.primary)
        } else {
            Text(verbatim: "\(fileTrayViewModel.count)")
                .font(LiveActivityFont.ear)
                .foregroundStyle(LiveActivityColor.secondary)
        }
    }

    /// The bubble shows the live count, not a logo.
    var minimal: some View {
        Text(verbatim: "\(fileTrayViewModel.count)")
            .font(LiveActivityFont.ear)
            .foregroundStyle(LiveActivityColor.primary)
    }
}
