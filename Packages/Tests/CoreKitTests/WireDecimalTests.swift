import XCTest
@testable import CoreKit

final class WireDecimalTests: XCTestCase {
    private func decode(_ json: String) throws -> WireDecimal {
        try JSONDecoder().decode(WireDecimal.self, from: Data(json.utf8))
    }

    func testAStringAndANumberBothDecode() throws {
        XCTAssertEqual(try decode(#""1234.5""#).value, Decimal(string: "1234.5"))
        XCTAssertEqual(try decode("1234.5").value, Decimal(string: "1234.5"))
        XCTAssertEqual(try decode(#""-42.75""#).value, Decimal(string: "-42.75"))
        XCTAssertEqual(try decode("0").value, 0)
    }

    func testValuesThatBinaryFractionsCannotHold() throws {
        XCTAssertEqual(try decode(#""0.1""#).value + decode(#""0.2""#).value, Decimal(string: "0.3"))
        XCTAssertEqual(try decode(#""1234567890.123456""#).value, Decimal(string: "1234567890.123456"))
    }

    func testAnUnreadableTextIsAFailureNotAZeroOrABeginning() {
        for bad in ["abc", "", "12.5kg", "1.2.3", "1e5"] {
            XCTAssertThrowsError(try decode("\"\(bad)\""), bad)
        }
    }

    func testRawKeepsTheDigitsAsSent() throws {
        XCTAssertEqual(try decode(#""1234.50""#).raw, "1234.50")
    }

    func testATypedFigureIsReadWholeOrNotAtAll() {
        XCTAssertEqual(WireDecimal.typed("12 000,50"), Decimal(string: "12000.50"))
        XCTAssertEqual(WireDecimal.typed("12\u{00A0}000"), 12000)
        XCTAssertEqual(WireDecimal.typed("0,5"), Decimal(string: "0.5"))
        XCTAssertEqual(WireDecimal.typed("12,"), 12)
        XCTAssertEqual(WireDecimal.typed(",5"), Decimal(string: "0.5"))
        XCTAssertEqual(WireDecimal.typed("-3,25"), Decimal(string: "-3.25"))
        for unreadable in ["12,,5", "1.234,56", "15MWh", "1e5", "", "-", ",", "12 €", "٣"] {
            XCTAssertNil(WireDecimal.typed(unreadable), unreadable)
        }
    }
}
