import Foundation
import TimeTrackerCore

/// Builds the one persistent `TimeStore` the whole app shares.
@MainActor
enum AppEnvironment {
    static func openStore() -> StoreBootstrap.Outcome {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unknown"
        #if DEBUG
        if let url = debugStoreURL() {
            return StoreBootstrap.open(storeURL: url, appVersion: version, clock: SystemTimeProvider())
        }
        if PerfHarness.paletteRuns() != nil {
            print("perf harness: -TTStorePath is required; refusing to measure against the live store")
            exit(EXIT_FAILURE)
        }
        #endif
        let live = URL.applicationSupportDirectory.appendingPathComponent("TimeTracker/store.sqlite")
        return StoreBootstrap.open(storeURL: live, appVersion: version, clock: SystemTimeProvider())
    }

    #if DEBUG
    /// DEBUG builds only: `-TTStorePath /path/store.sqlite` opens that file instead of the live store, so
    /// measurements and drills never touch real data (INV-12, spike 1.3).
    static func debugStoreURL(arguments: [String] = ProcessInfo.processInfo.arguments) -> URL? {
        guard let index = arguments.firstIndex(of: "-TTStorePath"), index + 1 < arguments.count else { return nil }
        return URL(fileURLWithPath: arguments[index + 1])
    }
    #endif

    /// First launch only: a few starter categories so the palette is usable immediately.
    static func seedDefaultCategories(_ store: TimeStore) {
        guard store.categories().isEmpty else { return }
        let defaults: [(String, CategoryTone)] = [("Work", CategoryTone.slate), ("Study", .meadow), ("Personal", .clay)]
        for (name, tone) in defaults {
            _ = try? store.addCategory(name: name, colorHex: tone.hex)
        }
    }
}
