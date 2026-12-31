#if DEBUG
import CoreKit
import Foundation
import os

/// Answers every request of a session from recorded files. The real client,
/// headers, decoding and caching all run; only the socket is replaced.
public final class FixtureURLProtocol: URLProtocol {
    private static let installed = OSAllocatedUnfairLock<FixtureCatalogue?>(initialState: nil)

    /// Put the fixtures in front of a session. Does nothing unless the process
    /// was started with the seam's argument.
    public static func install(_ catalogue: FixtureCatalogue, in configuration: URLSessionConfiguration) {
        guard UITestSeam.isActive else { return }
        use(catalogue, in: configuration)
    }

    static func use(_ catalogue: FixtureCatalogue?, in configuration: URLSessionConfiguration) {
        installed.withLock { $0 = catalogue }
        configuration.protocolClasses = [FixtureURLProtocol.self] + (configuration.protocolClasses ?? [])
    }

    static func remove() { installed.withLock { $0 = nil } }

    override public class func canInit(with request: URLRequest) -> Bool {
        installed.withLock { $0 != nil }
    }

    override public class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override public func startLoading() {
        guard let url = request.url, let catalogue = Self.installed.withLock({ $0 }) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }
        let answer = catalogue.answer(
            method: request.httpMethod ?? "GET", path: url.path, query: url.query,
            offline: UITestSeam.isOffline
        )
        let path = LoggablePath(url.path)
        switch answer {
        case .noSignal:
            Log.api.info("fixtures: no signal for \(path.value, privacy: .public)")
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
        case .response(let status, let body):
            Log.api.info("fixtures: \(status, privacy: .public) for \(path.value, privacy: .public)")
            let response = HTTPURLResponse(
                url: url, statusCode: status, httpVersion: "HTTP/1.1",
                headerFields: ["Content-Type": "application/json"]
            )!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: body)
            client?.urlProtocolDidFinishLoading(self)
        }
    }

    /// Every answer is given at once, so there is nothing to stop.
    override public func stopLoading() {}
}
#endif
