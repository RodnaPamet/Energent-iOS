import Foundation

/// How long a kind of cached value may be shown as current.
///
/// Every cached value is stored with the moment it was fetched and one of
/// these. A feature declares its own; there is no default on purpose, because
/// an old price must not look current for want of a decision.
public struct CacheLifetime: Hashable, Sendable {
    public let seconds: TimeInterval

    public init(seconds: TimeInterval) {
        precondition(seconds > 0, "a cached value needs a longest age")
        self.seconds = seconds
    }

    public static func minutes(_ count: Double) -> CacheLifetime { .init(seconds: count * 60) }
    public static func hours(_ count: Double) -> CacheLifetime { .init(seconds: count * 3600) }
}

/// How old the value on screen is. A screen cannot show a kept value without
/// being able to say so.
public enum Freshness: Equatable, Sendable {
    /// From the server just now.
    case fresh
    /// Kept from earlier, and still within its longest age.
    case stale(since: Date)
    /// Kept from earlier and older than its longest age: shown as out of date,
    /// never as the present value.
    case outOfDate(since: Date)

    /// How a kept value stands now. A fetch time in the future means the
    /// phone's clock was moved, so its real age is unknown: out of date.
    public static func kept(
        since fetchedAt: Date, lifetime: CacheLifetime, now: Date = Date()
    ) -> Freshness {
        let age = now.timeIntervalSince(fetchedAt)
        return (0...lifetime.seconds).contains(age) ? .stale(since: fetchedAt) : .outOfDate(since: fetchedAt)
    }

    public var isOutOfDate: Bool {
        if case .outOfDate = self { return true }
        return false
    }
}

/// What a read screen shows: waiting, a value with its age, or a refusal in
/// words a person can use.
public enum LoadState<Value: Equatable & Sendable>: Equatable, Sendable {
    case loading
    case loaded(Value, Freshness)
    case failed(String)

    public var value: Value? {
        if case .loaded(let value, _) = self { return value }
        return nil
    }

    public var freshness: Freshness? {
        if case .loaded(_, let freshness) = self { return freshness }
        return nil
    }

    public var failureText: String? {
        if case .failed(let message) = self { return message }
        return nil
    }
}
