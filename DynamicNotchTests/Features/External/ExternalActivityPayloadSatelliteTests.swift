//
//  ExternalActivityPayloadSatelliteTests.swift
//  DynamicNotchTests
//

import XCTest
@testable import DynamicNotch

final class ExternalActivityPayloadSatelliteTests: XCTestCase {
    func testSatellitesParseInOrderAndAcceptProviderStatusNames() throws {
        let payload = try XCTUnwrap(ExternalActivityPayload(fields: [
            "id": "ctx",
            "satellites": "running|completed|idle|interrupted|bogus|running"
        ]))

        XCTAssertEqual(payload.satellites, [.running, .done, .done, .failed, .running])
        XCTAssertEqual(payload.runningCount, 2)
    }

    func testNoSatellitesByDefault() throws {
        let payload = try XCTUnwrap(ExternalActivityPayload(fields: ["id": "ctx", "satellites": ""]))

        XCTAssertTrue(payload.satellites.isEmpty)
        XCTAssertTrue(payload.items.isEmpty)
    }

    func testItemsParseFromJSONAndSkipUntitledEntries() throws {
        let json = #"[{"title":"Explore notch layout code","detail":"Reading views","status":"running","since":1797291360,"kind":"Explore"},{"detail":"no title"},{"title":"Draft keys","status":"done","since":100,"until":200}]"#
        let payload = try XCTUnwrap(ExternalActivityPayload(fields: ["id": "ctx", "items": json]))

        XCTAssertEqual(payload.items.map(\.title), ["Explore notch layout code", "Draft keys"])
        XCTAssertEqual(payload.items[0].status, .running)
        XCTAssertEqual(payload.items[0].kind, "Explore")
        XCTAssertEqual(payload.items[0].since, Date(timeIntervalSince1970: 1797291360))
        XCTAssertEqual(payload.items[1].status, .done)
        XCTAssertEqual(payload.items[1].until?.timeIntervalSince(payload.items[1].since!), 100)
    }

    func testMalformedItemsAreIgnored() throws {
        let payload = try XCTUnwrap(ExternalActivityPayload(fields: ["id": "ctx", "items": "{not json"]))

        XCTAssertTrue(payload.items.isEmpty)
    }

    func testItemsMakeTheActivityExpandableAndTaller() throws {
        let plain = ExternalActivityNotchContent(payload: try XCTUnwrap(ExternalActivityPayload(fields: ["id": "ctx"])))
        let withItems = ExternalActivityNotchContent(payload: try XCTUnwrap(ExternalActivityPayload(fields: [
            "id": "ctx",
            "items": #"[{"title":"a"},{"title":"b"}]"#
        ])))

        XCTAssertFalse(plain.isExpandable)
        XCTAssertTrue(withItems.isExpandable)
        XCTAssertGreaterThan(
            withItems.expandedSize(baseWidth: 200, baseHeight: 32).height,
            plain.expandedSize(baseWidth: 200, baseHeight: 32).height
        )
    }
}
