import Foundation

/// The one place a company path starts: `/api/c/<company>`.
///
/// A path needs a company to be named. There is no default and no last-used
/// company here, so a request can never go to a company the person did not
/// open. When none is open the path has nothing after the prefix, no route
/// matches it, and the client refuses it before sending (`isUnscoped`).
///
/// No other file may write `/api/c/`; scripts/guards.py fails on it.
public enum CompanyPath {
    package static let prefix = "/api/c/"

    /// `/api/c/<company>`, or the bare prefix when no company is given.
    public static func root(for company: String?) -> String {
        prefix + (company.map(URLEscape.segment) ?? "")
    }

    /// The company a path names, or nil when it is not a company path or
    /// names none.
    package static func slug(in path: String) -> String? {
        guard path.hasPrefix(prefix) else { return nil }
        let slug = path.dropFirst(prefix.count).prefix { $0 != "/" && $0 != "?" }
        guard !slug.isEmpty else { return nil }
        return String(slug).removingPercentEncoding
    }

    /// A company path with no company in it: what `root(for: nil)` builds.
    package static func isUnscoped(_ path: String) -> Bool {
        let bare = path.prefix { $0 != "?" }
        return bare == prefix || bare.hasPrefix(prefix + "/")
    }
}
