import Foundation

/// The language of the app. Bulgarian, until the person chooses English in the
/// app. The phone's own language is never read.
public enum AppLanguage: String, CaseIterable, Codable, Sendable {
    case bg
    case en

    /// The default, and the fallback for anything not understood.
    public static let standard = AppLanguage.bg

    package static let storageKey = "app.language"

    /// The person's choice, or Bulgarian.
    public static func chosen(in defaults: UserDefaults = .standard) -> AppLanguage {
        defaults.string(forKey: storageKey).flatMap(AppLanguage.init(rawValue:)) ?? standard
    }

    public func choose(in defaults: UserDefaults = .standard) {
        defaults.set(rawValue, forKey: Self.storageKey)
    }

    /// For dates and numbers: Bulgaria's region in both languages, so English
    /// text keeps the euro, 24 hours and the day before the month.
    public var locale: Locale {
        switch self {
        case .bg: Locale(identifier: "bg_BG")
        case .en: Locale(identifier: "en_BG")
        }
    }
}

/// Texts of a String Catalog, in the language the person chose and not in the
/// one the phone would pick.
public struct Texts: Sendable {
    private let bundle: Bundle

    public init(bundle: Bundle) { self.bundle = bundle }

    /// The text of a key. A text missing in English is given in Bulgarian and
    /// logged. One missing in Bulgarian cannot ship: scripts/guards.py fails
    /// the build.
    public func text(_ key: String, in language: AppLanguage = .chosen()) -> String {
        if let found = lookup(key, language) { return found }
        Log.language.error("no \(language.rawValue, privacy: .public) text for \(key, privacy: .public)")
        return lookup(key, .standard) ?? key
    }

    private func lookup(_ key: String, _ language: AppLanguage) -> String? {
        guard let path = bundle.path(forResource: language.rawValue, ofType: "lproj"),
              let table = Bundle(path: path)
        else { return nil }
        // A value no text can have, so a missing key is told from a text that
        // equals its key.
        let missing = "\u{0}"
        let found = table.localizedString(forKey: key, value: missing, table: nil)
        return found == missing ? nil : found
    }
}

/// CoreKit's own texts.
package enum CoreTexts {
    package static let all = Texts(bundle: .module)
}
