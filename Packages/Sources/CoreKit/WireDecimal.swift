import Foundation

/// A decimal number as this API sends it: a string from a database column, a
/// number from a route that maps its rows. Both are read, and neither passes
/// through `Double`: prices and energy are money, and binary fractions round.
///
/// Writing a number for a person belongs to DesignKit, not here.
public struct WireDecimal: Decodable, Hashable, Sendable {
    public let value: Decimal

    /// The digits as sent, for diagnosis only.
    package let raw: String

    public init(_ value: Decimal) {
        self.value = value
        self.raw = "\(value)"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let text = try? container.decode(String.self) {
            guard let parsed = Self.exact(text) else {
                throw DecodingError.dataCorrupted(.init(
                    codingPath: decoder.codingPath,
                    debugDescription: "Not a decimal: \(text)"
                ))
            }
            value = parsed
            raw = text
            return
        }
        let number = try container.decode(Decimal.self)
        value = number
        raw = "\(number)"
    }

    /// A figure as a person typed it: «12 000,50», «0.5», «12,». Nil when the
    /// text is not wholly a number.
    ///
    /// Spaces group digits and are dropped; a comma is the decimal mark. A
    /// figure with both a thousands dot and a decimal comma is refused rather
    /// than guessed at.
    public static func typed(_ text: String) -> Decimal? {
        let cleaned = text
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "\u{00A0}", with: "")
            .replacingOccurrences(of: "\u{202F}", with: "")
            .replacingOccurrences(of: ",", with: ".")
        return exact(cleaned)
    }

    /// The whole text is checked first, because `Decimal(string:)` reads the
    /// longest valid beginning and ignores the rest: «12,,5» became 12.
    private static func exact(_ text: String) -> Decimal? {
        let unsigned = text.hasPrefix("-") ? text.dropFirst() : Substring(text)
        let parts = unsigned.split(separator: ".", omittingEmptySubsequences: false)
        let isDigit: (Character) -> Bool = { $0.isASCII && $0.isNumber }
        guard parts.count <= 2,
              parts.allSatisfy({ $0.allSatisfy(isDigit) }),
              unsigned.contains(where: isDigit)
        else { return nil }
        return Decimal(string: text, locale: wireLocale)
    }

    /// The wire uses a dot whatever the phone's region says.
    private static let wireLocale = Locale(identifier: "en_US_POSIX")
}
