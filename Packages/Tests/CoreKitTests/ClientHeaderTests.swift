import XCTest
@testable import CoreKit

final class ClientHeaderTests: XCTestCase {
    private func request() throws -> URLRequest {
        URLRequest(url: try XCTUnwrap(URL(string: "https://example.invalid/x")))
    }

    func testMajorAndMinorOnly() {
        XCTAssertEqual(ClientHeader.make(shortVersion: "0.1.0"), "ios/0.1")
        XCTAssertEqual(ClientHeader.make(shortVersion: "1.12"), "ios/1.12")
        XCTAssertEqual(ClientHeader.make(shortVersion: "1"), "ios/1.0")
    }

    func testAVersionOutsideTheGrammarSendsNoHeader() {
        for bad in [nil, "", "1.0+481", "1.x", "1234.0", "1.2345", "٣.١", " 1.0", "1..0"] {
            XCTAssertNil(ClientHeader.make(shortVersion: bad), bad ?? "nil")
        }
    }

    func testStampSetsBothHeadersAndNothingElse() throws {
        var stamped = try request()
        ClientHeader.stamp(&stamped, client: "ios/2.3")
        XCTAssertEqual(stamped.allHTTPHeaderFields?.count, 2)
        XCTAssertEqual(stamped.value(forHTTPHeaderField: "x-energy-client"), "ios/2.3")
        XCTAssertEqual(stamped.value(forHTTPHeaderField: "x-energy-client-version"), "1")
    }

    func testAnUnreadableVersionStillDeclaresTheContract() throws {
        var stamped = try request()
        ClientHeader.stamp(&stamped, client: ClientHeader.make(shortVersion: "1.x"))
        XCTAssertNil(stamped.value(forHTTPHeaderField: "x-energy-client"))
        XCTAssertEqual(stamped.value(forHTTPHeaderField: "x-energy-client-version"), "1")
    }
}

final class AppVersionTests: XCTestCase {
    func testTheBuildIsNamedAsTestFlightNamesIt() {
        XCTAssertEqual(AppVersion.text(short: "0.1.0", build: "5.1"), "0.1.0 (5.1)")
        XCTAssertEqual(AppVersion.text(short: "0.1.0", build: " "), "0.1.0")
        XCTAssertNil(AppVersion.text(short: "", build: "5.1"))
    }
}

final class NoURLCacheTests: XCTestCase {
    func testOurSessionsKeepNothing() {
        let configuration = NoURLCache.configuration()
        XCTAssertNil(configuration.urlCache)
        XCTAssertEqual(configuration.requestCachePolicy, .reloadIgnoringLocalCacheData)
    }

    func testAnotherServerGetsNoCookieAndNoPassword() {
        let configuration = NoURLCache.thirdPartyConfiguration()
        XCTAssertNil(configuration.urlCache)
        XCTAssertNil(configuration.httpCookieStorage)
        XCTAssertNil(configuration.urlCredentialStorage)
        XCTAssertFalse(configuration.httpShouldSetCookies)
    }
}
