#if DEBUG
import Foundation

/// The switch that lets a UI test reach screens behind sign-in, on recorded
/// answers. It is read from the arguments the process was started with and
/// from nothing else, so being a debug build does not turn it on.
///
/// Every line of this module is inside `#if DEBUG`: the project setting that
/// leaves files out of a release build does not reach packages.
/// scripts/guards.py checks the source and scripts/scan_release.sh the
/// compiled release code.
public enum UITestSeam {
    /// No leading dash: `-name value` would become a stored preference.
    public static let launchArgument = "ENERGENT_UITEST_FIXTURES"

    /// Beside `launchArgument`: requests fail as they do with no signal.
    public static let offlineArgument = "ENERGENT_UITEST_OFFLINE"

    public static let isActive = isActive(in: ProcessInfo.processInfo.arguments)
    public static let isOffline = isOffline(in: ProcessInfo.processInfo.arguments)

    static func isActive(in arguments: [String]) -> Bool { arguments.contains(launchArgument) }

    static func isOffline(in arguments: [String]) -> Bool {
        isActive(in: arguments) && arguments.contains(offlineArgument)
    }
}
#endif
