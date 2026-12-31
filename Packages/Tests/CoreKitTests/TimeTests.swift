import XCTest
@testable import CoreKit

final class WireDateTests: XCTestCase {
    func testTheServersSpellingsAreRead() {
        let expected = 1_789_715_520.0
        for text in ["2026-09-18T07:12:00.000Z", "2026-09-18T07:12:00Z",
                     "2026-09-18T10:12:00.000+03:00", "2026-09-18T10:12:00+03:00"] {
            XCTAssertEqual(WireDate.instant(text)?.timeIntervalSince1970, expected, text)
        }
    }

    func testATextThatNamesNoMomentIsRefused() {
        for text in ["2026-09-18", "2026-09-18T07:12:00", "not a date", "", " 2026-09-18T07:12:00Z"] {
            XCTAssertNil(WireDate.instant(text), text)
        }
    }

    func testAWrittenInstantReadsBack() throws {
        for seconds in [1_789_715_520.0, 1_789_715_520.123, -0.5] {
            let text = WireDate.text(Date(timeIntervalSince1970: seconds))
            let back = try XCTUnwrap(WireDate.instant(text), text)
            XCTAssertEqual(back.timeIntervalSince1970, seconds, accuracy: 0.0005, text)
        }
        XCTAssertEqual(WireDate.text(Date(timeIntervalSince1970: 1_789_715_520)), "2026-09-18T07:12:00.000Z")
    }
}

final class WireDayTests: XCTestCase {
    func testADayIsThreeNumbersAndARealDate() throws {
        XCTAssertEqual(try XCTUnwrap(WireDay("2028-02-29")).text, "2028-02-29")
        for bad in ["2027-02-29", "2026-13-01", "2026-1-01", "26-01-01", "2026-01-01T00:00:00Z", ""] {
            XCTAssertNil(WireDay(bad), bad)
        }
    }

    func testADayStartsAtMidnightInSofiaWhateverThePhoneSays() throws {
        let winter = try XCTUnwrap(WireDay("2026-01-15")?.start())
        let summer = try XCTUnwrap(WireDay("2026-07-15")?.start())
        XCTAssertEqual(WireDate.text(winter), "2026-01-14T22:00:00.000Z")
        XCTAssertEqual(WireDate.text(summer), "2026-07-14T21:00:00.000Z")
        XCTAssertEqual(WireDay(winter), WireDay("2026-01-15"))
        XCTAssertEqual(WireDay(winter.addingTimeInterval(-1)), WireDay("2026-01-14"))
    }

    func testTheDaysOfTheClockChangeHave23And25Hours() throws {
        func hours(_ from: String, _ to: String) throws -> Double {
            let start = try XCTUnwrap(WireDay(from)?.start())
            let end = try XCTUnwrap(WireDay(to)?.start())
            return end.timeIntervalSince(start) / 3600
        }
        XCTAssertEqual(try hours("2026-03-29", "2026-03-30"), 23)
        XCTAssertEqual(try hours("2026-10-25", "2026-10-26"), 25)
    }

    func testDaysSortAndTravelAsText() throws {
        let days = try JSONDecoder().decode([WireDay].self, from: Data(#"["2026-10-02","2026-09-30"]"#.utf8))
        XCTAssertEqual(days.sorted().map(\.text), ["2026-09-30", "2026-10-02"])
        XCTAssertEqual(String(decoding: try JSONEncoder().encode(days), as: UTF8.self), #"["2026-10-02","2026-09-30"]"#)
        XCTAssertThrowsError(try JSONDecoder().decode([WireDay].self, from: Data(#"["2026-02-30"]"#.utf8)))
    }
}

final class FreshnessTests: XCTestCase {
    private let fetched = Date(timeIntervalSince1970: 1_800_000_000)
    private let lifetime = CacheLifetime.minutes(15)

    private func kept(after seconds: TimeInterval) -> Freshness {
        .kept(since: fetched, lifetime: lifetime, now: fetched.addingTimeInterval(seconds))
    }

    func testAKeptValueOlderThanItsLimitIsOutOfDate() {
        XCTAssertEqual(kept(after: 60), .stale(since: fetched))
        XCTAssertEqual(kept(after: 900), .stale(since: fetched))
        XCTAssertEqual(kept(after: 901), .outOfDate(since: fetched))
        XCTAssertTrue(kept(after: 901).isOutOfDate)
    }

    func testAMovedClockDoesNotMakeAnOldValueCurrent() {
        XCTAssertEqual(kept(after: -60), .outOfDate(since: fetched))
    }

    func testAScreenCanAlwaysSayHowOldItsValueIs() {
        let state = LoadState.loaded(5, kept(after: 901))
        XCTAssertEqual(state.value, 5)
        XCTAssertEqual(state.freshness?.isOutOfDate, true)
        XCTAssertNil(state.failureText)
    }
}
