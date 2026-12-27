import SwiftUI
import TimeTrackerCore

enum AppTheme: String, CaseIterable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    @MainActor func apply() {
        switch self {
        case .system: NSApp.appearance = nil
        case .light: NSApp.appearance = NSAppearance(named: .aqua)
        case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// The app lives in the menu bar; closing the Journal window must not quit it.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    /// Clicking the Dock icon while no window is open should show the Journal.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { AppRouter.shared.openJournal() }
        return true
    }
}

@main
struct TimeTrackerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var session = Session.open()
    @AppStorage(ReportTimeZone.key) private var reportTimeZoneIdentifier = ""
    @AppStorage("appearance") private var theme: AppTheme = .system

    var body: some Scene {
        Settings {
            switch session {
            case .ready(let model, _):
                SettingsView(store: model.store, zoneIdentifier: $reportTimeZoneIdentifier, theme: $theme)
                    .onChange(of: theme) { theme.apply() }
            case .recovery(let report): StoreRecoveryView(report: report) { session = .open() }
            }
        }

        Window("Journal", id: "journal") {
            Group {
                switch session {
                case .ready(let model, _):
                    JournalRootView(model: model, zoneIdentifier: reportTimeZoneIdentifier)
                case .recovery(let report):
                    StoreRecoveryView(report: report) { session = .open() }
                }
            }
            .background(RouterCapture())
            .onChange(of: theme, initial: true) { theme.apply() }
        }
        .defaultLaunchBehavior(.presented)
        .commands { JournalTabCommands() }
    }

    private enum Session {
        case ready(AppModel, AppCoordinator)
        case recovery(RecoveryReport)

        @MainActor
        static func open() -> Self {
            UITestMode.resetDefaults()
            let store: TimeStore
            switch AppEnvironment.openStore() {
            case .ready(let existing):
                store = existing
            case .freshInstall(let fresh):
                AppEnvironment.seedDefaultCategories(fresh)
                store = fresh
            case .recovery(let report):
                return .recovery(report)
            }
            let model = AppModel(store: store)
            return .ready(model, AppCoordinator(model: model))
        }
    }
}
