//
//  TrayActiveNotchView.swift
//  DynamicNotch
//
//  Created by Евгений Петрукович on 4/26/26.
//

import SwiftUI

struct TrayActiveNotchView: NotchCompactView {
    @Environment(\.isNotchlessScreen) private var isNotchlessScreen
    @ObservedObject var fileTrayViewModel: FileTrayViewModel

    var compactLeadingPadding: CGFloat? { isNotchlessScreen ? 9 : 14 }
    var compactTrailingPadding: CGFloat? { isNotchlessScreen ? 9 : 14 }

    /// Same placement as the expanded ears: tray glyph left, item count right.
    var compactLeading: some View {
        LiveActivityGlyph(systemName: "tray.full.fill", tint: LiveActivityColor.primary)
    }

    var compactTrailing: some View {
        Text(verbatim: "\(fileTrayViewModel.count)")
            .font(LiveActivityFont.ear)
            .foregroundStyle(LiveActivityColor.secondary)
    }

    /// The bubble shows the live count, not a logo.
    var minimal: some View {
        Text(verbatim: "\(fileTrayViewModel.count)")
            .font(LiveActivityFont.ear)
            .foregroundStyle(LiveActivityColor.primary)
    }
}
