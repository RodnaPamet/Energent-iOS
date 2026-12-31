import Foundation

/// The two headers every request of this app carries:
///
///     x-energy-client: ios/<major>.<minor>     which build, for counting only
///     x-energy-client-version: <contract>      which contract the build reads
///
/// They stay apart because only the second may cost a request: the server
/// answers 426 to a contract below its floor, and the app then says "update".
/// Every request is stamped here; a test finds one that is not.
public enum ClientHeader {
    package static let clientName = "x-energy-client"
    package static let contractName = "x-energy-client-version"

    /// The API contract this build was written against. Raise it only in a
    /// release whose code reads the newer shapes: ahead of the code, a build
    /// is served answers it cannot read; behind it, it is refused too early.
    package static let contractVersion = 1

    package static let client: String? = make(shortVersion:
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String)

    /// `0.1.0` becomes `ios/0.1`. Nil when the version does not fit the
    /// server's grammar (1 to 3 ASCII digits each): no header counts as
    /// "unknown", while an invented `0.0` would count as a real version.
    package static func make(shortVersion: String?) -> String? {
        let parts = (shortVersion ?? "").split(separator: ".", omittingEmptySubsequences: false)
        func component(_ index: Int) -> String? {
            guard index < parts.count else { return nil }
            let text = String(parts[index])
            guard (1...3).contains(text.count), text.allSatisfy({ $0.isASCII && $0.isNumber })
            else { return nil }
            return text
        }
        guard let major = component(0),
              let minor = parts.count > 1 ? component(1) : "0"
        else { return nil }
        return "ios/\(major).\(minor)"
    }

    /// `client` is a parameter only for tests; the app always uses the default.
    package static func stamp(_ request: inout URLRequest, client: String? = ClientHeader.client) {
        request.setValue(String(contractVersion), forHTTPHeaderField: contractName)
        guard let client else { return }
        request.setValue(client, forHTTPHeaderField: clientName)
    }
}
