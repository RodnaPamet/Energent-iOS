import Foundation

/// The one place a value becomes part of a request address.
///
/// The client takes paths and queries as they are, so each value is encoded
/// exactly once, by the code that builds the path. Only that code knows
/// whether a `/` or a `?` separates parts or belongs to an id.
public enum URLEscape {
    /// RFC 3986 "unreserved", written out in ASCII. `CharacterSet.alphanumerics`
    /// also holds Cyrillic letters and would escape `-` and `_`.
    static let unreserved = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
    )

    /// One path segment. An id can neither add a segment nor start a query.
    public static func segment(_ value: String) -> String { escaped(value) }

    /// A value in a query. `&`, `=` and `+` are escaped too: a cursor is
    /// base64 and may hold the last two.
    public static func queryValue(_ value: String) -> String { escaped(value) }

    private static func escaped(_ value: String) -> String {
        // Never nil: a Swift String always has a UTF-8 form.
        value.addingPercentEncoding(withAllowedCharacters: unreserved) ?? value
    }

    /// Whether `text` is well-formed percent-encoded ASCII over `allowed`.
    /// Checked before `URLComponents` sees it, because `percentEncodedPath`
    /// stops the app on a raw space or a `%zz` instead of failing softly.
    package static func isPercentEncoded(_ text: String, allowed: CharacterSet) -> Bool {
        let scalars = Array(text.unicodeScalars)
        var index = 0
        while index < scalars.count {
            let scalar = scalars[index]
            if scalar == "%" {
                guard index + 2 < scalars.count,
                      scalars[index + 1].properties.isASCIIHexDigit,
                      scalars[index + 2].properties.isASCIIHexDigit
                else { return false }
                index += 3
                continue
            }
            guard scalar.isASCII, allowed.contains(scalar) else { return false }
            index += 1
        }
        return true
    }
}
