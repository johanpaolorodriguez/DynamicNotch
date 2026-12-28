//
//  ExternalActivityCardTests.swift
//  DynamicNotchTests
//

import XCTest
@testable import DynamicNotch

final class ExternalActivityCardTests: XCTestCase {
    private func card(_ fields: [String: String]) throws -> ExternalActivityCard {
        ExternalActivityCard(payload: try XCTUnwrap(ExternalActivityPayload(
            fields: ["id": "test"].merging(fields) { _, new in new }
        )))
    }

    func testDetailMovesIntoTheBarAndItsLastPartToTheRightEnd() throws {
        let card = try card(["title": "ClimbWell", "detail": "iPhone 17 · flow 3 of 6 · 3 queued", "value": "50%", "progress": "0.5"])

        XCTAssertEqual(card.value, "50%")
        XCTAssertEqual(card.bar, .init(progress: 0.5, label: "iPhone 17", detail: "flow 3 of 6", note: "3 queued"))
        XCTAssertEqual(card.detail, "")
        XCTAssertEqual(card.size.height, 106)
    }

    func testTokenCountStaysInTheHeaderAndTheSubagentCountMovesIntoTheBar() throws {
        let card = try card([
            "title": "DynamicNotch audit", "detail": "Opus 5.5 · 62% of 200k", "value": "124k", "progress": "0.62",
            "satellites": "running|running|done",
            "items": #"[{"title":"Audit","status":"running"},{"title":"Draft","status":"running"},{"title":"Read","status":"done"}]"#
        ])

        XCTAssertEqual(card.value, "124k")
        XCTAssertEqual(card.bar?.label, "Opus 5.5")
        XCTAssertEqual(card.bar?.detail, "62% of 200k")
        XCTAssertEqual(card.bar?.note, "2 running")
        XCTAssertEqual(card.rows.count, 2)
        XCTAssertEqual(card.size.height, 38 + 20 + 12 + 36 + 10 + 44)
    }

    func testProgressWithoutAValueShowsThePercent() throws {
        let card = try card(["title": "Time Machine", "detail": "Backup HD", "progress": "0.42"])

        XCTAssertEqual(card.value, "42%")
        XCTAssertEqual(card.bar, .init(progress: 0.42, label: "Backup HD", detail: "", note: ""))
    }

    func testFailedCountInTheBarIsAWarning() throws {
        XCTAssertEqual(try card(["title": "Annotate", "detail": "12 of 31 · 1 failed", "progress": "0.39"]).bar?.isWarning, true)
        XCTAssertEqual(try card(["title": "Capture", "detail": "iPhone 17 · 3 queued", "progress": "0.5"]).bar?.isWarning, false)
    }

    func testAlertWithAButtonAndDetailMatchesTheBoard() throws {
        let retry = try card(["title": "Deploy failed", "detail": "pnpm deploy", "value": "exit 1", "button": "Retry", "buttonOpen": "/tmp"])
        let plain = try card(["title": "app build", "detail": "pnpm build", "value": "2:14"])

        XCTAssertEqual(retry.size.height, 83)
        XCTAssertEqual(plain.size.height, 76)
    }
}
