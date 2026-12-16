//
//  ExternalActivityBodyTests.swift
//  DynamicNotchTests
//

import XCTest
@testable import DynamicNotch

final class ExternalActivityBodyTests: XCTestCase {
    private let baseHeight: CGFloat = 38

    private func payload(_ fields: [String: String]) throws -> ExternalActivityPayload {
        try XCTUnwrap(ExternalActivityPayload(fields: ["id": "test"].merging(fields) { _, new in new }))
    }

    private func items(_ entries: [(title: String, status: String, since: Int?, until: Int?)]) -> String {
        let objects = entries.map { entry -> String in
            var parts = [#""title":"\#(entry.title)""#, #""status":"\#(entry.status)""#]
            if let since = entry.since { parts.append(#""since":\#(since)"#) }
            if let until = entry.until { parts.append(#""until":\#(until)"#) }
            return "{" + parts.joined(separator: ",") + "}"
        }
        return "[" + objects.joined(separator: ",") + "]"
    }

    func testAgentsShowOnlyRunningRowsAndStayUnderTheCap() throws {
        let body = ExternalActivityBody(
            payload: try payload([
                "detail": "Opus 5.5 · 124k of 200k · session 63%",
                "satellites": "running|running|done",
                "items": items([
                    ("Audit expanded layouts", "running", 100, nil),
                    ("Draft hook", "running", 200, nil),
                    ("Read tests", "running", 300, nil),
                    ("Reviewed keys", "done", 50, 80)
                ])
            ]),
            baseHeight: baseHeight
        )

        XCTAssertEqual(body.rows.map(\.title), ["Audit expanded layouts", "Draft hook"])
        XCTAssertFalse(body.rows.contains { $0.status != .running })
        XCTAssertEqual(body.height, 38 + 8 + 2 * 24)
        let size = LiveActivityLayout.expandedSize(baseWidth: 190, baseHeight: baseHeight, bodyHeight: body.height)
        XCTAssertLessThanOrEqual(size.height, LiveActivityLayout.maxExpandedHeight)
    }

    func testCaptureFoldsFinishedFlowsIntoOneRow() throws {
        let body = ExternalActivityBody(
            payload: try payload([
                "detail": "iPhone 17 · flow 3 of 6 · 3 queued",
                "value": "50%",
                "items": items([
                    ("Onboarding", "running", 1000, nil),
                    ("Paywall", "done", 100, 150),
                    ("Settings", "done", 110, 227)
                ])
            ]),
            baseHeight: baseHeight
        )

        XCTAssertEqual(body.rows.count, 2)
        XCTAssertTrue(body.rows[0].isRunning)
        XCTAssertEqual(body.rows[1].title, "Paywall, Settings")
        XCTAssertEqual(body.rows[1].detail, "done")
        XCTAssertEqual(body.rows[1].status, .done)
        XCTAssertEqual(body.rows[1].until?.timeIntervalSince(body.rows[1].since!), 127)
        XCTAssertFalse(body.showsBar, "Rows take the place of the bar")
    }

    func testFailedFlowMakesTheFoldedRowFailed() throws {
        let body = ExternalActivityBody(
            payload: try payload([
                "detail": "x",
                "items": items([("Paywall", "done", 1, 2), ("Settings", "failed", 1, 3)])
            ]),
            baseHeight: baseHeight
        )

        XCTAssertEqual(body.rows.map(\.detail), ["failed"])
        XCTAssertEqual(body.rows.map(\.status), [.failed])
    }

    func testFinishedRowsAreDroppedWhenSatellitesCountThem() throws {
        let body = ExternalActivityBody(
            payload: try payload([
                "detail": "x",
                "satellites": "done|done",
                "items": items([("Paywall", "done", 1, 2)])
            ]),
            baseHeight: baseHeight
        )

        XCTAssertTrue(body.rows.isEmpty)
    }

    func testProgressBarShowsOnlyWithoutRows() throws {
        let bar = ExternalActivityBody(
            payload: try payload(["title": "Annotate", "detail": "12 of 31", "progress": "0.39"]),
            baseHeight: baseHeight
        )
        let withRows = ExternalActivityBody(
            payload: try payload([
                "detail": "12 of 31",
                "progress": "0.39",
                "items": items([("Screens", "running", 1, nil)])
            ]),
            baseHeight: baseHeight
        )

        XCTAssertTrue(bar.showsBar)
        XCTAssertEqual(bar.height, 38 + 8 + 5)
        XCTAssertFalse(withRows.showsBar)
    }

    func testRowsNeverPushTheBodyPast160() throws {
        let many = (0..<10).map { i -> (title: String, status: String, since: Int?, until: Int?) in ("Task \(i)", "running", i, nil) }
        let body = ExternalActivityBody(
            payload: try payload(["detail": "sub", "items": items(many)]),
            baseHeight: baseHeight
        )

        XCTAssertEqual(body.rows.count, 2)
        let size = LiveActivityLayout.expandedSize(baseWidth: 190, baseHeight: baseHeight, bodyHeight: body.height)
        XCTAssertLessThanOrEqual(size.height, LiveActivityLayout.maxExpandedHeight)
    }

    func testSingleLineTitleFitsMoreRows() throws {
        let many = (0..<10).map { i -> (title: String, status: String, since: Int?, until: Int?) in ("Task \(i)", "running", i, nil) }
        let body = ExternalActivityBody(
            payload: try payload(["items": items(many)]),
            baseHeight: baseHeight
        )

        XCTAssertEqual(body.rows.count, 3)
    }

    func testElapsedText() {
        XCTAssertEqual(ExternalActivityBody.elapsedText(0), "0:00")
        XCTAssertEqual(ExternalActivityBody.elapsedText(127), "2:07")
        XCTAssertEqual(ExternalActivityBody.elapsedText(3725), "1:02:05")
    }
}
