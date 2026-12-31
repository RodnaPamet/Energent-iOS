import Foundation

/// An enum the server may extend. A value this build does not know becomes
/// `unknownCase`, so one new kind cannot take a whole list off the screen.
/// Anything that is not a string or null is still an error.
public protocol LenientDecodable: RawRepresentable, CaseIterable, Decodable
where RawValue == String {
    static var unknownCase: Self { get }
}

extension LenientDecodable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        guard !container.decodeNil() else {
            self = Self.unknownCase
            return
        }
        let folded = try container.decode(String.self).lowercased()
        self = Self.allCases.first { $0.rawValue.lowercased() == folded } ?? Self.unknownCase
    }
}
