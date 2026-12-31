import CoreKit
import XCTest
@testable import TestSeamKit

final class FixtureSeamTests: XCTestCase {
    private let catalogue = FixtureCatalogue(
        answersOffline: ["/api/auth/me"],
        name: { path, query in
            switch (path, query) {
            case ("/api/auth/me", _): "me"
            case ("/api/list", "kind=wind"): "wind"
            case ("/api/list", _): "list"
            case ("/api/gone", _): "gone"
            default: nil
            }
        },
        data: { $0 == "gone" ? nil : Data(#"{"file":"\#($0)"}"#.utf8) }
    )

    private func answer(_ method: String, _ path: String, _ query: String? = nil, offline: Bool = false)
        -> (status: Int, body: String)? {
        guard case .response(let status, let body) =
            catalogue.answer(method: method, path: path, query: query, offline: offline)
        else { return nil }
        return (status, String(decoding: body, as: UTF8.self))
    }

    func testAReadIsAnsweredFromItsFile() {
        XCTAssertEqual(answer("GET", "/api/list")?.body, #"{"file":"list"}"#)
        XCTAssertEqual(answer("GET", "/api/list", "kind=wind")?.body, #"{"file":"wind"}"#)
    }

    func testAGapIsVisible() {
        XCTAssertEqual(answer("GET", "/api/unknown")?.status, 501)
        XCTAssertEqual(answer("GET", "/api/gone")?.status, 500)
    }

    func testAWriteIsRefused() throws {
        for method in ["POST", "PUT", "PATCH", "DELETE"] {
            let refusal = try XCTUnwrap(answer(method, "/api/list"))
            XCTAssertEqual(refusal.status, 501, method)
            XCTAssertTrue(refusal.body.contains("WRITE_REFUSED"), method)
        }
    }

    func testWithNoSignalOnlyThePersonIsKnown() {
        XCTAssertNil(answer("GET", "/api/list", offline: true))
        XCTAssertEqual(answer("GET", "/api/auth/me", offline: true)?.status, 200)
    }

    func testOnlyTheArgumentSwitchesTheSeamOn() {
        XCTAssertFalse(UITestSeam.isActive(in: ["app"]))
        XCTAssertTrue(UITestSeam.isActive(in: ["app", UITestSeam.launchArgument]))
        XCTAssertFalse(UITestSeam.isOffline(in: ["app", UITestSeam.offlineArgument]))
        XCTAssertFalse(UITestSeam.isActive, "this process was started without the argument")
    }

    func testASessionIsAnsweredWithoutASocket() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        FixtureURLProtocol.use(catalogue, in: configuration)
        defer { FixtureURLProtocol.remove() }
        let url = try XCTUnwrap(URL(string: "https://example.invalid/api/list"))
        let (data, response) = try await URLSession(configuration: configuration).data(from: url)
        XCTAssertEqual((response as? HTTPURLResponse)?.statusCode, 200)
        XCTAssertEqual(String(decoding: data, as: UTF8.self), #"{"file":"list"}"#)
    }

    func testInstallDoesNothingWithoutTheArgument() {
        let configuration = URLSessionConfiguration.ephemeral
        FixtureURLProtocol.install(catalogue, in: configuration)
        XCTAssertFalse(configuration.protocolClasses?.contains { $0 == FixtureURLProtocol.self } ?? false)
    }
}
