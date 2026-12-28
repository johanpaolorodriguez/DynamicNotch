//
//  AirDropExpandedActiveNotchView.swift
//  DynamicNotch
//

import SwiftUI

/// Expanded transfer on the shared frame: the glyph in the left ear, the percentage (or outcome) in the
/// right ear, the file name and status under it, and a progress bar. No buttons.
struct AirDropExpandedActiveNotchView: View {
    @Environment(\.isNotchlessScreen) private var isNotchless
    @ObservedObject var airDropViewModel: AirDropNotchViewModel
    @Environment(\.locale) private var locale

    var body: some View {
        if let transfer = airDropViewModel.activeTransfer {
            if isNotchless {
                LiveActivityCard(
                    title: DragAndDropTarget.airDrop.earTitle(locale: locale),
                    value: statusText(for: transfer),
                    valueColor: transfer.status.isFailed ? LiveActivityCardStyle.warning : LiveActivityCardStyle.secondary
                ) {
                    DragAndDropTarget.airDrop.earGlyph
                } content: {
                    LiveActivityCardBar(
                        progress: transfer.status == .completed ? 1 : transfer.progress,
                        tint: statusColor(for: transfer),
                        label: transfer.fileName
                    )
                }
            } else {
                notchBody(for: transfer)
            }
        }
    }

    private func notchBody(for transfer: AirDropTransferInfo) -> some View {
        LiveActivityExpandedLayout {
            DragAndDropTarget.airDrop.earGlyph
        } trailingEar: {
            trailingValue(for: transfer)
        } content: {
            VStack(alignment: .leading, spacing: 8) {
                LiveActivityTitleStack(
                    title: transfer.fileName,
                    subtitle: statusText(for: transfer)
                )
                LiveActivityProgressBar(
                    progress: transfer.status == .completed ? 1 : transfer.progress,
                    tint: statusColor(for: transfer)
                )
            }
        }
    }

    @ViewBuilder
    private func trailingValue(for transfer: AirDropTransferInfo) -> some View {
        switch transfer.status {
        case .transferring:
            Text(verbatim: "\(transfer.percentage)%")
                .foregroundStyle(Color.blue)

        case .completed:
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Color.green)

        case .failed:
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Color.red)
        }
    }

    private func statusText(for transfer: AirDropTransferInfo) -> String {
        switch transfer.status {
        case .transferring:
            return locale.dn("notch.dragDrop.sending", fallback: "Sending items...")
        case .completed:
            return locale.dn("notch.dragDrop.transferComplete", fallback: "Transfer complete")
        case .failed(let message):
            return message.isEmpty ? locale.dn("notch.dragDrop.transferFailed", fallback: "Transfer failed") : message
        }
    }

    private func statusColor(for transfer: AirDropTransferInfo) -> Color {
        switch transfer.status {
        case .transferring:
            return .blue
        case .completed:
            return .green
        case .failed:
            return .red
        }
    }
}
