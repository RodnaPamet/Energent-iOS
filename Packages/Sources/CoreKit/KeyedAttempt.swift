import Foundation

/// One attempt to save one body, with the idempotency key it is sent under.
/// The same body tried again keeps its key, so a save whose answer was lost is
/// not made twice; a changed body gets a new one.
public struct KeyedAttempt<Body: Equatable & Sendable>: Equatable, Sendable {
    public let body: Body
    public let key: String

    public static func next(for body: Body, after previous: KeyedAttempt?) -> KeyedAttempt {
        if let previous, previous.body == body { return previous }
        return KeyedAttempt(body: body, key: UUID().uuidString)
    }
}
