import XCTest
@testable import CoreKit

final class PagedResponseTests: XCTestCase {
    private struct Row: Decodable, Sendable, Equatable { let id: String }

    private func decode(_ json: String) throws -> PagedResponse<Row> {
        try JSONDecoder().decode(PagedResponse<Row>.self, from: Data(json.utf8))
    }

    func testBothCollectionKeysAreRead() throws {
        let rows = try decode(#"{"rows":[{"id":"a"}],"nextCursor":"abc"}"#)
        XCTAssertEqual(rows.items, [Row(id: "a")])
        XCTAssertEqual(rows.nextCursor, "abc")
        XCTAssertFalse(rows.truncated)

        let items = try decode(#"{"items":[{"id":"a"}],"pageInfo":{"hasNextPage":true,"endCursor":"c1","totalCount":97}}"#)
        XCTAssertEqual(items.items, [Row(id: "a")])
        XCTAssertEqual(items.pageInfo?.endCursor, "c1")
        XCTAssertEqual(items.pageInfo?.totalCount, 97)
    }

    func testNeitherKeyIsAnErrorAndNotAnEmptyList() {
        for body in ["{}", #"{"truncated":false}"#] {
            XCTAssertThrowsError(try decode(body)) { error in
                guard case DecodingError.keyNotFound = error else { return XCTFail("\(error)") }
            }
        }
        XCTAssertEqual(try decode(#"{"rows":[]}"#).items, [])
    }

    func testABadRowIsNotReportedAsAMissingCollection() {
        XCTAssertThrowsError(try decode(#"{"rows":[{"id":42}]}"#)) { error in
            if case DecodingError.keyNotFound = error { XCTFail("\(error)") }
        }
    }

    func testTruncationIsNotSwallowed() throws {
        XCTAssertTrue(try decode(#"{"rows":[{"id":"a"}],"truncated":true}"#).truncated)
    }

    func testBothKeysAtOnceIsRecorded() throws {
        let page = try decode(#"{"rows":[{"id":"a"}],"items":[{"id":"b"}]}"#)
        XCTAssertEqual(page.items, [Row(id: "a")])
        XCTAssertEqual(page.collectionKey, "rows+items")
    }
}

final class LenientEnumTests: XCTestCase {
    private enum Kind: String, LenientDecodable {
        case solar = "SOLAR", wind = "WIND", unknown
        static let unknownCase = Kind.unknown
    }

    func testANewKindDoesNotFailTheList() throws {
        let kinds = try JSONDecoder().decode([Kind].self, from: Data(#"["SOLAR","wind","TIDAL",null]"#.utf8))
        XCTAssertEqual(kinds, [.solar, .wind, .unknown, .unknown])
    }

    func testAnotherTypeIsStillAnError() {
        XCTAssertThrowsError(try JSONDecoder().decode([Kind].self, from: Data("[1]".utf8)))
    }
}

final class WriteTests: XCTestCase {
    func testTheSameBodyKeepsItsKey() {
        let first = KeyedAttempt.next(for: "a", after: nil)
        XCTAssertEqual(KeyedAttempt.next(for: "a", after: first).key, first.key)
        XCTAssertNotEqual(KeyedAttempt.next(for: "b", after: first).key, first.key)
    }

    func testATimeoutMeansUnknown() {
        XCTAssertTrue(WriteOutcome.neverSent(URLError(.notConnectedToInternet)))
        XCTAssertTrue(WriteOutcome.neverSent(URLError(.cannotFindHost)))
        XCTAssertFalse(WriteOutcome.neverSent(URLError(.timedOut)))
        XCTAssertFalse(WriteOutcome.neverSent(URLError(.networkConnectionLost)))
    }

    func testALoggedPathHasNoQuery() {
        XCTAssertEqual(LoggablePath("/api/c/a/plants?owner=x").value, "/api/c/a/plants")
    }
}
