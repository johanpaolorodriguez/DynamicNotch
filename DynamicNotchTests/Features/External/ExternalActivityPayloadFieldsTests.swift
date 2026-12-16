//
//  ExternalActivityPayloadFieldsTests.swift
//  DynamicNotchTests
//

import XCTest
@testable import DynamicNotch

final class ExternalActivityPayloadFieldsTests: XCTestCase {
    func testOldPayloadParsesWithNewFieldsEmpty() throws {
        let payload = try XCTUnwrap(ExternalActivityPayload(fields: [
            "id": "build",
            "title": "Build",
            "value": "42%",
            "progress": "0.42",
            "tint": "blue"
        ]))

        XCTAssertEqual(payload.value, "42%")
        XCTAssertEqual(payload.progress, 0.42)
        XCTAssertEqual(payload.compactValue, "")
        XCTAssertFalse(payload.hasButton)
        XCTAssertEqual(payload.buttonOpen, "")
        XCTAssertEqual(payload.buttonRun, "")
    }

    func testCompactValueParses() throws {
        let payload = try XCTUnwrap(ExternalActivityPayload(fields: [
            "id": "done",
            "action": "alert",
            "value": "6m 12s",
            "compact": "Done"
        ]))

        XCTAssertEqual(payload.value, "6m 12s")
        XCTAssertEqual(payload.compactValue, "Done")
    }

    func testButtonNeedsLabelAndAction() throws {
        let withAction = try XCTUnwrap(ExternalActivityPayload(fields: [
            "id": "deploy",
            "button": "Retry",
            "buttonOpen": " https://example.com/retry "
        ]))
        let labelOnly = try XCTUnwrap(ExternalActivityPayload(fields: [
            "id": "deploy",
            "button": "Retry"
        ]))
        let actionOnly = try XCTUnwrap(ExternalActivityPayload(fields: [
            "id": "deploy",
            "buttonOpen": "/tmp"
        ]))

        XCTAssertTrue(withAction.hasButton)
        XCTAssertEqual(withAction.buttonOpen, "https://example.com/retry")
        XCTAssertFalse(labelOnly.hasButton)
        XCTAssertFalse(actionOnly.hasButton)
    }

    func testButtonRunIsOnlyTakenFromNotifications() throws {
        let fields = ["id": "deploy", "button": "Retry", "buttonRun": "pnpm deploy"]

        let fromURL = try XCTUnwrap(ExternalActivityPayload(fields: fields))
        let fromNotification = try XCTUnwrap(ExternalActivityPayload(fields: fields, allowsRun: true))

        XCTAssertEqual(fromURL.buttonRun, "")
        XCTAssertFalse(fromURL.hasButton)
        XCTAssertEqual(fromNotification.buttonRun, "pnpm deploy")
        XCTAssertTrue(fromNotification.hasButton)
    }

    func testInfiniteDurationKeepsAlertUntilDismissed() throws {
        let payload = try XCTUnwrap(ExternalActivityPayload(fields: [
            "id": "job",
            "action": "alert",
            "duration": "inf"
        ]))

        XCTAssertTrue(payload.duration.isInfinite)
    }

    func testNonPositiveDurationKeepsDefault() throws {
        let payload = try XCTUnwrap(ExternalActivityPayload(fields: ["id": "job", "duration": "0"]))

        XCTAssertEqual(payload.duration, 3)
    }
}
