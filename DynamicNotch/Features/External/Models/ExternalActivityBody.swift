//
//  ExternalActivityBody.swift
//  DynamicNotch
//
//  What an external activity draws under its ear row on the hardware notch: which rows, whether the progress bar shows,
//  and the body height. The notch content (its size) and the view (its rows) both read this, so
//  they agree, and the expanded island never passes the 160 pt HIG cap.
//

import Foundation

struct ExternalActivityBody: Equatable {
    /// One line of the body: a running sub-task, or the finished ones folded into one line.
    struct Row: Equatable, Identifiable {
        let id: Int
        var title: String
        var detail: String
        var status: ExternalActivityPayload.Satellite
        var since: Date?
        var until: Date?

        init(
            id: Int,
            title: String,
            detail: String = "",
            status: ExternalActivityPayload.Satellite,
            since: Date? = nil,
            until: Date? = nil
        ) {
            self.id = id
            self.title = title
            self.detail = detail
            self.status = status
            self.since = since
            self.until = until
        }

        init(item: ExternalActivityPayload.Item) {
            self.init(
                id: item.id,
                title: item.title,
                detail: item.detail,
                status: item.status,
                since: item.since,
                until: item.until
            )
        }

        /// Finished sub-tasks as one line: their names joined, "done" (or "failed" if any failed),
        /// and the span from the first start to the last finish.
        static func folded(_ items: [ExternalActivityPayload.Item]) -> Row {
            let failed = items.contains { $0.status == .failed }
            return Row(
                id: -1,
                title: items.map(\.title).joined(separator: ", "),
                detail: failed ? "failed" : "done",
                status: failed ? .failed : .done,
                since: items.compactMap(\.since).min(),
                until: items.compactMap(\.until).max()
            )
        }

        var isRunning: Bool { status == .running }
    }

    /// One row: 14 pt name line plus its spacing.
    static let rowHeight: CGFloat = 24
    static let rowsTopSpacing: CGFloat = 8
    static let barTopSpacing: CGFloat = 8
    static let barHeight: CGFloat = 5
    /// Title (15 pt) over subtitle (15 pt).
    static let titleBlockHeight: CGFloat = 38
    /// Title alone, when there is no subtitle.
    static let singleTitleHeight: CGFloat = 20

    /// Running rows first, then the folded finished row. With `satellites` set the ear dots already
    /// count finished sub-tasks, so finished rows are not listed at all.
    let rows: [Row]
    /// The progress bar. Rows take its place: an activity with items shows its progress in the ear only.
    let showsBar: Bool
    /// Height of the body under the ear row.
    let height: CGFloat

    init(payload: ExternalActivityPayload, baseHeight: CGFloat) {
        let titleHeight = payload.detail.isEmpty ? Self.singleTitleHeight : Self.titleBlockHeight
        let rows = Array(Self.allRows(for: payload).prefix(Self.maxRows(baseHeight: baseHeight, titleHeight: titleHeight)))

        self.rows = rows
        self.showsBar = payload.progress != nil && payload.items.isEmpty

        var height = titleHeight
        if !rows.isEmpty {
            height += Self.rowsTopSpacing + CGFloat(rows.count) * Self.rowHeight
        } else if showsBar {
            height += Self.barTopSpacing + Self.barHeight
        }
        self.height = height
    }

    /// Every row the activity has, before the notch's height cap.
    static func allRows(for payload: ExternalActivityPayload) -> [Row] {
        var rows = payload.items
            .filter { $0.status == .running }
            .map(Row.init(item:))
        let finished = payload.items.filter { $0.status != .running }
        if payload.satellites.isEmpty, !finished.isEmpty {
            rows.append(Row.folded(finished))
        }
        return rows
    }

    /// Rows that fit under the 160 pt cap, given the camera band height.
    static func maxRows(baseHeight: CGFloat, titleHeight: CGFloat) -> Int {
        let fixed = baseHeight
            + LiveActivityLayout.bodyTopSpacing
            + LiveActivityLayout.bottomPadding
            + titleHeight
            + rowsTopSpacing
        let room = LiveActivityLayout.maxExpandedHeight - fixed
        return max(0, Int((room / rowHeight).rounded(.down)))
    }

    /// m:ss, or h:mm:ss from an hour on.
    static func elapsedText(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        if total >= 3600 {
            return String(format: "%d:%02d:%02d", total / 3600, total / 60 % 60, total % 60)
        }
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
