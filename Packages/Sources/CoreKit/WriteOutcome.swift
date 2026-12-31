import Foundation

/// What a failed connection says about a write.
public enum WriteOutcome {
    /// The request certainly never reached the server, so it may be sent
    /// again. Everything else, a timeout first of all, means "unknown": the
    /// server may have saved it, and the app must ask or use the same key.
    public static func neverSent(_ error: URLError) -> Bool {
        switch error.code {
        case .notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff, .callIsActive,
             .cannotFindHost, .dnsLookupFailed, .cannotConnectToHost:
            true
        default:
            false
        }
    }
}
