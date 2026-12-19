import SwiftUI
import TimeTrackerCore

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

    var body: some Scene {
        MenuBarExtra {
            switch session {
            case .ready(let model, let coordinator):
                MenuBarContent(model: model, onTogglePalette: coordinator.palette.toggle)
            case .recovery(let report):
                StoreRecoveryView(report: report) { session = .open() }
            }
        } label: {
            Group {
                switch session {
                case .ready(let model, _):
                    if let title = model.menuBarTitle {
                        Text(title).monospacedDigit()
                            .accessibilityLabel(model.menuBarAccessibilityLabel)
                    } else {
                        Image(systemName: "clock")
                            .accessibilityLabel(model.menuBarAccessibilityLabel)
                    }
                case .recovery:
                    Image(systemName: "exclamationmark.triangle")
                        .accessibilityLabel("Time Tracker recovery")
                }
            }
            .background(RouterCapture())
        }
        .menuBarExtraStyle(.window)

        Settings {
            switch session {
            case .ready(let model, _): SettingsView(store: model.store)
            case .recovery(let report): StoreRecoveryView(report: report) { session = .open() }
            }
        }

        Window("Journal", id: "journal") {
            switch session {
            case .ready(let model, _): JournalRootView(model: model)
            case .recovery(let report): StoreRecoveryView(report: report) { session = .open() }
            }
        }
    }

    private enum Session {
        case ready(AppModel, AppCoordinator)
        case recovery(RecoveryReport)

        @MainActor
        static func open() -> Self {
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
