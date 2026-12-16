//
//  AirDropActiveNotchView.swift
//  DynamicNotch
//

import SwiftUI

/// Compact transfer: the AirDrop glyph on the left, the transfer ring on the right. The bubble is the ring alone.
struct AirDropActiveNotchView: NotchCompactView {
    @ObservedObject var airDropViewModel: AirDropNotchViewModel

    var compactLeading: some View {
        DragAndDropTarget.airDrop.earGlyph
    }

    var compactTrailing: some View {
        statusIndicator(size: LiveActivityLayout.earGlyphSize, lineWidth: 2.6)
    }

    var minimal: some View {
        statusIndicator(size: 26, lineWidth: 3)
    }

    @ViewBuilder
    private func statusIndicator(size: CGFloat, lineWidth: CGFloat) -> some View {
        switch airDropViewModel.activeTransfer?.status {
        case .completed:
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(Color.green)

        case .failed:
            Image(systemName: "exclamationmark.circle.fill")
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(Color.red)

        case .transferring, .none:
            LiveActivityRing(
                progress: airDropViewModel.activeTransfer?.progress ?? 0,
                tint: .blue,
                size: size,
                lineWidth: lineWidth
            )
        }
    }
}
