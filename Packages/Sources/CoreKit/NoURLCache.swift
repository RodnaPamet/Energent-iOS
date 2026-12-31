import Foundation

/// Sessions that keep nothing on disk. The system's own cache would store
/// answers in the clear, outside the app's cache, which knows whose they are
/// and is emptied at sign-out.
public enum NoURLCache {
    /// For our own server.
    package static func configuration() -> URLSessionConfiguration {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        return configuration
    }

    /// For anyone else's server: no cookies and no stored passwords either.
    package static func thirdPartyConfiguration() -> URLSessionConfiguration {
        let configuration = configuration()
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCredentialStorage = nil
        configuration.timeoutIntervalForRequest = 15
        configuration.waitsForConnectivity = false
        return configuration
    }

    /// Call once at launch, for system code that uses the shared cache.
    public static func install() {
        URLCache.shared.removeAllCachedResponses()
        URLCache.shared = URLCache(memoryCapacity: 0, diskCapacity: 0, directory: nil)
    }
}
