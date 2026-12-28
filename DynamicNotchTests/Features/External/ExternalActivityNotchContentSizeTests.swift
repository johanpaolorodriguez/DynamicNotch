//
//  ExternalActivityNotchContentSizeTests.swift
//  DynamicNotchTests
//

import XCTest
@testable import DynamicNotch

final class ExternalActivityNotchContentSizeTests: XCTestCase {
    private let baseWidth: CGFloat = 190
    private let baseHeight: CGFloat = 38

    private func activity(_ fields: [String: String]) throws -> ExternalActivityNotchContent {
        ExternalActivityNotchContent(payload: try XCTUnwrap(ExternalActivityPayload(
            fields: ["id": "test"].merging(fields) { _, new in new }
        )))
    }

    func testExpandedActivityStaysOnTheHIGFrame() throws {
        let agents = try activity([
            "title": "DynamicNotch audit",
            "detail": "Opus 5.5 · 124k of 200k · session 63%",
            "satellites": "running|running|done",
            "items": #"[{"title":"Audit","status":"running","since":1},{"title":"Draft","status":"running","since":2},{"title":"Read","status":"running","since":3}]"#
        ])

        let size = agents.expandedSize(baseWidth: baseWidth, baseHeight: baseHeight)

        XCTAssertEqual(size.width, LiveActivityLayout.expandedWidth)
        XCTAssertGreaterThanOrEqual(size.height, LiveActivityLayout.minExpandedHeight)
        XCTAssertLessThanOrEqual(size.height, LiveActivityLayout.maxExpandedHeight)
        XCTAssertEqual(size.height, 154, "Two rows under a title and subtitle, on the 38 pt camera band")
    }

    func testBackgroundJobWithoutRowsIsShorterThanAgents() throws {
        let job = try activity(["title": "app build", "detail": "pnpm -C app build · started 15:42", "value": "2:14"])

        let size = job.expandedSize(baseWidth: baseWidth, baseHeight: baseHeight)

        XCTAssertEqual(size.height, 38 + 6 + 38 + 16)
    }

    func testProgressBarAddsItsHeightWhenThereAreNoRows() throws {
        let annotate = try activity([
            "title": "ClimbWell · drafting fixes",
            "detail": "12 of 31 screens · 1 failed",
            "progress": "0.39"
        ])

        let size = annotate.expandedSize(baseWidth: baseWidth, baseHeight: baseHeight)

        XCTAssertEqual(size.height, 38 + 6 + 38 + 8 + 5 + 16)
    }

    func testCompactSidesAreFiftySixPointsEachWay() throws {
        let content = try activity(["title": "x", "value": "2:14"])

        let size = content.compactSize(baseWidth: baseWidth, baseHeight: baseHeight)

        XCTAssertEqual(size.width, baseWidth + LiveActivityLayout.compactSideWidth * 2)
        XCTAssertEqual(size.height, baseHeight)
    }

    func testAlertUsesTheExpandedCardAndNeverBubbles() throws {
        let payload = try XCTUnwrap(ExternalActivityPayload(fields: [
            "id": "done",
            "action": "alert",
            "title": "Task finished",
            "detail": "DynamicNotch · 9 mocks drawn",
            "value": "6m 12s",
            "open": "t3code://thread/1"
        ]))
        let alert = ExternalAlertNotchContent(payload: payload)
        let card = ExternalActivityNotchContent(payload: payload)

        XCTAssertEqual(
            alert.compactSize(baseWidth: baseWidth, baseHeight: baseHeight),
            card.expandedSize(baseWidth: baseWidth, baseHeight: baseHeight)
        )
        XCTAssertFalse(alert.supportsMinimalPresentation)
        XCTAssertEqual(alert.compactCornerRadius(baseRadius: 12).bottom, LiveActivityLayout.expandedBottomCornerRadius)
    }

    func testIslandPillShowsOneValueAtTheDefaultWidth() throws {
        let agent = try activity(["title": "Audit", "app": "com.apple.finder", "value": "124k", "progress": "0.62"])
        let long = try activity(["title": "Capture", "icon": "iphone", "value": "Onboarding with a long flow name"])

        XCTAssertEqual(agent.dynamicIslandSize(baseWidth: 78, baseHeight: 32), CGSize(width: 136, height: 32))
        XCTAssertGreaterThan(long.dynamicIslandSize(baseWidth: 78, baseHeight: 32).width, 136)
        XCTAssertEqual(ExternalActivityCompactMetrics.trailingPadding(for: agent.payload, pillHeight: 32), 12)
    }

    func testNotchlessUsesTheCardSize() throws {
        let content = try activity(["title": "x", "detail": "y", "progress": "0.5"])

        XCTAssertEqual(
            content.expandedDynamicIslandSize(baseWidth: baseWidth, baseHeight: baseHeight),
            CGSize(width: 380, height: 106)
        )
        XCTAssertTrue(content.supportsMinimalPresentation)
    }
}
