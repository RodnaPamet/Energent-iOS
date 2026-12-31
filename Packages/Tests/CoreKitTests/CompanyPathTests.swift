import XCTest
@testable import CoreKit

final class CompanyPathTests: XCTestCase {
    func testAPathNamesItsCompany() {
        XCTAssertEqual(CompanyPath.root(for: "solar-1") + "/plants", "/api/c/solar-1/plants")
        XCTAssertEqual(CompanyPath.slug(in: "/api/c/solar-1/plants?x=1"), "solar-1")
        XCTAssertEqual(CompanyPath.slug(in: "/api/c/solar-1"), "solar-1")
    }

    func testNoOpenCompanyIsNowhereAndNeverADefault() {
        let path = CompanyPath.root(for: nil) + "/plants?limit=5"
        XCTAssertTrue(CompanyPath.isUnscoped(path))
        XCTAssertTrue(CompanyPath.isUnscoped(CompanyPath.root(for: nil)))
        XCTAssertTrue(CompanyPath.isUnscoped(CompanyPath.root(for: "")))
        XCTAssertNil(CompanyPath.slug(in: path))
        XCTAssertFalse(CompanyPath.isUnscoped(CompanyPath.root(for: "a") + "/x"))
    }

    func testAPersonalPathIsNoCompanys() {
        XCTAssertNil(CompanyPath.slug(in: "/api/me/devices"))
        XCTAssertFalse(CompanyPath.isUnscoped("/api/account/profile"))
    }

    func testASlugCannotLeaveItsSegment() {
        let path = CompanyPath.root(for: "../a?b") + "/plants"
        XCTAssertEqual(path, "/api/c/..%2Fa%3Fb/plants")
        XCTAssertEqual(CompanyPath.slug(in: path), "../a?b")
    }
}

final class URLEscapeTests: XCTestCase {
    func testAValueIsEncodedOnceAndSafeCharactersStay() {
        XCTAssertEqual(URLEscape.segment("plant_a-1.x~"), "plant_a-1.x~")
        XCTAssertEqual(URLEscape.segment("a/b?c#d%"), "a%2Fb%3Fc%23d%25")
        XCTAssertEqual(URLEscape.queryValue("ab+c/d=="), "ab%2Bc%2Fd%3D%3D")
        XCTAssertEqual(URLEscape.queryValue("вятър").removingPercentEncoding, "вятър")
    }

    func testMalformedTextIsSeenBeforeTheSystemStopsOnIt() {
        let allowed = CharacterSet.urlPathAllowed
        for good in ["/api/x", "/a%2Fb", ""] {
            XCTAssertTrue(URLEscape.isPercentEncoded(good, allowed: allowed), good)
        }
        for bad in ["/a b", "/вятър", "/50%", "/%zz", "/%2"] {
            XCTAssertFalse(URLEscape.isPercentEncoded(bad, allowed: allowed), bad)
        }
    }
}
