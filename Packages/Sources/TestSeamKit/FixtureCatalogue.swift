#if DEBUG
import Foundation

/// Which recorded answer belongs to which read. The app builds it from its own
/// path builders, so a route that moves takes its fixture with it.
public struct FixtureCatalogue: Sendable {
    /// The file name, without `.json`, for a path and its query.
    let name: @Sendable (_ path: String, _ query: String?) -> String?

    /// The bytes of a fixture file, or nil when the bundle does not hold it.
    let data: @Sendable (_ name: String) -> Data?

    /// Reads that answer even with no signal: who is signed in and to which
    /// company. A real phone knows both without a network.
    let answersOffline: Set<String>

    public init(
        answersOffline: Set<String> = [],
        name: @escaping @Sendable (_ path: String, _ query: String?) -> String?,
        data: @escaping @Sendable (_ name: String) -> Data?
    ) {
        self.answersOffline = answersOffline
        self.name = name
        self.data = data
    }

    /// Fixtures from the resources of a bundle.
    public init(
        bundle: Bundle,
        answersOffline: Set<String> = [],
        name: @escaping @Sendable (_ path: String, _ query: String?) -> String?
    ) {
        let folder = bundle.bundleURL
        self.init(answersOffline: answersOffline, name: name) { file in
            Bundle(url: folder)?.url(forResource: file, withExtension: "json")
                .flatMap { try? Data(contentsOf: $0) }
        }
    }

    /// What a request gets, decided without a network and without a bundle.
    enum Answer: Equatable {
        case noSignal
        case response(status: Int, body: Data)
    }

    func answer(method: String, path: String, query: String?, offline: Bool) -> Answer {
        if offline, !answersOffline.contains(path) { return .noSignal }
        // A write that seemed to succeed would one day be tried with the seam off.
        guard method == "GET" else {
            return refusal(501, "WRITE_REFUSED", "the UI test seam serves reads only")
        }
        // A gap must be visible: 501, never a plausible 200.
        guard let file = name(path, query) else {
            return refusal(501, "NO_FIXTURE", "no recorded answer for \(path)")
        }
        guard let body = data(file) else {
            return refusal(500, "FIXTURE_MISSING", "\(file).json is not in the bundle")
        }
        return .response(status: 200, body: body)
    }

    /// The server's own shape of a refusal, so the app reads it the usual way.
    private func refusal(_ status: Int, _ code: String, _ message: String) -> Answer {
        let body = ["error": ["code": code, "message": message]]
        return .response(status: status, body: (try? JSONEncoder().encode(body)) ?? Data("{}".utf8))
    }
}
#endif
