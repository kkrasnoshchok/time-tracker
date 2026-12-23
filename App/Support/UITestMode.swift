import Foundation

/// Launch switches for the UI tests (`UITests/`), like a `?e2e=1` flag in a web app.
///
/// The tests launch the `TimeTrackerUITestHost` copy of the app, which has its own bundle id, so its
/// UserDefaults (where the hotkeys live) are not the real app's. The mode is ignored in the real app
/// even if someone passes the flag, so it can never wipe the user's settings or data.
enum UITestMode {
    static let launchArgument = "-uiTesting"
    static let openSettingsArgument = "-uiTestingOpenSettings"
    static let realAppBundleID = "dev.hesoyam.TimeTracker"

    static var isActive: Bool {
        isActive(arguments: ProcessInfo.processInfo.arguments, bundleID: Bundle.main.bundleIdentifier)
    }

    static func isActive(arguments: [String], bundleID: String?) -> Bool {
        guard let bundleID, bundleID != realAppBundleID else { return false }
        return arguments.contains(launchArgument)
    }

    static var opensSettings: Bool {
        isActive && ProcessInfo.processInfo.arguments.contains(openSettingsArgument)
    }

    /// Every test starts from the default hotkeys.
    static func resetDefaults() {
        guard isActive, let id = Bundle.main.bundleIdentifier else { return }
        UserDefaults.standard.removePersistentDomain(forName: id)
    }
}
