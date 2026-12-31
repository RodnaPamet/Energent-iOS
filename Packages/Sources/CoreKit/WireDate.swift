import Foundation

/// Moments and calendar days as the server writes them. Everything shown to a
/// person goes through `BgDate` in DesignKit.
public enum WireDate {
    /// `2026-09-18T07:12:00.000Z`, with or without the fraction, with `Z` or
    /// an offset. A text without a zone is refused: it names no moment.
    public static func instant(_ text: String) -> Date? {
        (try? withFraction.parse(text)) ?? (try? whole.parse(text))
    }

    /// The form the server's own `toISOString()` writes, to the millisecond.
    public static func text(_ date: Date) -> String {
        let milliseconds = Int64((date.timeIntervalSince1970 * 1000).rounded())
        var (seconds, fraction) = milliseconds.quotientAndRemainder(dividingBy: 1000)
        if fraction < 0 { seconds -= 1; fraction += 1000 }
        let wholeSeconds = Date(timeIntervalSince1970: TimeInterval(seconds)).formatted(.iso8601)
        let digits = String(String(1000 + fraction).dropFirst())
        return "\(wholeSeconds.dropLast()).\(digits)Z"
    }

    private static let withFraction =
        Date.ISO8601FormatStyle(timeZoneSeparator: .colon, includingFractionalSeconds: true)
    private static let whole = Date.ISO8601FormatStyle(timeZoneSeparator: .colon)
}

/// A calendar day without a time, such as the day of a contract or a price.
///
/// It is three numbers and not a `Date`, so a phone abroad cannot move it to
/// the day before. `start(in:)` turns it into a moment, in Sofia unless the
/// caller names another zone.
public struct WireDay: Codable, Hashable, Comparable, Sendable {
    public let year: Int
    public let month: Int
    public let day: Int

    /// `Europe/Sofia` is in every version of the zone database iOS ships.
    public static let sofia = TimeZone(identifier: "Europe/Sofia")!

    public init?(_ text: String) {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts.map(\.count) == [4, 2, 2],
              parts.allSatisfy({ $0.allSatisfy { $0.isASCII && $0.isNumber } }),
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2])
        else { return nil }
        let components = DateComponents(year: year, month: month, day: day)
        guard components.isValidDate(in: Self.calendar(.gmt)) else { return nil }
        (self.year, self.month, self.day) = (year, month, day)
    }

    /// The day a moment falls on in a zone.
    public init(_ date: Date, in zone: TimeZone = WireDay.sofia) {
        let parts = Self.calendar(zone).dateComponents([.year, .month, .day], from: date)
        (year, month, day) = (parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// The first moment of the day in a zone.
    public func start(in zone: TimeZone = WireDay.sofia) -> Date? {
        Self.calendar(zone).date(from: DateComponents(year: year, month: month, day: day))
    }

    public var text: String { String(format: "%04d-%02d-%02d", year, month, day) }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let day = WireDay(text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not a day: \(text)")
        }
        self = day
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(text)
    }

    public static func < (lhs: WireDay, rhs: WireDay) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    private static func calendar(_ zone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }
}
