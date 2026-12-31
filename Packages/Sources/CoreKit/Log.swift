import Foundation
import os

/// The app's log. No function here takes a token, a body or a person's data;
/// where size matters it takes a count of bytes.
package enum Log {
    /// One value for every kit. The app's bundle id is still to be confirmed
    /// (owner decision O1), so it is written here once.
    package static let subsystem = "bg.energent.app"

    package static let api = Logger(subsystem: subsystem, category: "api")
    package static let cache = Logger(subsystem: subsystem, category: "cache")
    package static let language = Logger(subsystem: subsystem, category: "language")
}

/// A request path without its query. The only way to hand a path to the log,
/// so a query cannot get there by being forgotten.
package struct LoggablePath: Sendable {
    package let value: String

    package init(_ pathAndQuery: String) {
        value = String(pathAndQuery.prefix { $0 != "?" })
    }
}
