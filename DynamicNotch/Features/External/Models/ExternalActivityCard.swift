//
//  ExternalActivityCard.swift
//  DynamicNotch
//
//  What an external activity draws on the floating island's card: the header value, the detail
//  line or the progress bar's text, and the rows. The notch content (its size) and the view both
//  read this, so they agree.
//

import SwiftUI

struct ExternalActivityCard: Equatable {
    struct Bar: Equatable {
        var progress: Double
        var label: String
        var detail: String
        /// Right end of the bar, in grey.
        var note: String
        /// The note reports a failure, so it is red instead of grey.
        var isWarning = false
    }

    /// Right end of the header, in the activity's colour, as in the compact pill.
    let value: String
    /// Line under the title; empty when a progress bar carries the text.
    let detail: String
    let bar: Bar?
    let rows: [ExternalActivityBody.Row]
    let hasPill: Bool

    /// With progress, the " · " parts of the payload's detail move into the bar: the first is its
    /// label, the rest its detail. The sub-task count takes the bar's right end; without sub-tasks the
    /// last part does ("iPhone 17 · flow 3 of 6 · 3 queued").
    init(payload: ExternalActivityPayload) {
        rows = ExternalActivityBody.allRows(for: payload)
        hasPill = payload.hasButton
        let subtasks = Self.subtaskSummary(payload.satellites)

        guard let progress = payload.progress else {
            value = [subtasks, payload.value.isEmpty ? nil : payload.value].compactMap { $0 }.joined(separator: " · ")
            detail = payload.detail
            bar = nil
            return
        }

        value = payload.value.isEmpty ? "\(Int((progress * 100).rounded()))%" : payload.value
        detail = ""
        var parts = payload.detail.components(separatedBy: " · ").filter { !$0.isEmpty }
        let note = subtasks ?? (parts.count > 1 ? parts.removeLast() : "")
        bar = Bar(
            progress: progress,
            label: parts.first ?? "",
            detail: parts.dropFirst().joined(separator: " · "),
            note: note,
            isWarning: note.hasSuffix("failed")
        )
    }

    var size: CGSize {
        let style = LiveActivityCardStyle.self
        return style.size(
            hasDetail: !detail.isEmpty,
            hasPill: hasPill,
            bodyHeight: bodyHeight,
            bodySpacing: bodySpacing
        )
    }

    /// Rows directly under the header sit closer to it than a bar does.
    var bodySpacing: CGFloat {
        bar == nil ? LiveActivityCardStyle.rowsTopSpacing : LiveActivityCardStyle.bodySpacing
    }

    private var bodyHeight: CGFloat {
        let style = LiveActivityCardStyle.self
        let barHeight = bar == nil ? 0 : style.barHeight
        let gap = bar == nil || rows.isEmpty ? 0 : style.rowsTopSpacing
        return barHeight + gap + style.rowsHeight(count: rows.count)
    }

    /// "2 running" while any are, else "3 done" or "1 failed".
    private static func subtaskSummary(_ satellites: [ExternalActivityPayload.Satellite]) -> String? {
        guard !satellites.isEmpty else { return nil }
        let running = satellites.filter { $0 == .running }.count
        if running > 0 { return "\(running) running" }
        let failed = satellites.filter { $0 == .failed }.count
        return failed > 0 ? "\(failed) failed" : "\(satellites.count) done"
    }
}
