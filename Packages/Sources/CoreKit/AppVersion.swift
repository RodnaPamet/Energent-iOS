import Foundation

/// The version as TestFlight names it: `0.1.0 (5.1)`.
public enum AppVersion {
    package static func text(short: String?, build: String?) -> String? {
        guard let short = short?.trimmingCharacters(in: .whitespaces), !short.isEmpty else { return nil }
        guard let build = build?.trimmingCharacters(in: .whitespaces), !build.isEmpty else { return short }
        return "\(short) (\(build))"
    }

    public static let current: String? = text(
        short: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
        build: Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
    )
}
