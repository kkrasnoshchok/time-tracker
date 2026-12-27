import Foundation
import TimeTrackerCore

/// Builds the one persistent `TimeStore` the whole app shares.
@MainActor
enum AppEnvironment {
    static var backups: StoreBackups {
        StoreBackups(storeURL: storeURL, appVersion: version, clock: SystemTimeProvider())
    }

    private static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unknown"
    }

    private static var storeURL: URL {
        #if DEBUG
        if let url = debugStoreURL() { return url }
        if Bundle.main.bundleIdentifier == UITestMode.testAppBundleID { return temporaryTestStoreURL }
        if isHostedTest {
            let path = ProcessInfo.processInfo.environment["TT_TEST_STORE_PATH"]
            if let path, path.hasPrefix("/") { return URL(fileURLWithPath: path) }
            return temporaryTestStoreURL
        }
        #endif
        return URL.applicationSupportDirectory.appendingPathComponent("TimeTracker/store.sqlite")
    }

    static func openStore() -> StoreBootstrap.Outcome {
        if Bundle.main.bundleIdentifier == UITestMode.testAppBundleID {
            #if DEBUG
            if UITestMode.isActive {
                do {
                    let store = try TimeStore.inMemory(time: SystemTimeProvider())
                    return .freshInstall(store)
                } catch {
                    fatalError("Cannot open the in-memory store: \(error)")
                }
            }
            let timestamp = UserDefaults.standard.double(forKey: "TTUITestNow")
            guard let url = debugStoreURL(), timestamp.isFinite, timestamp > 0 else { exit(EXIT_FAILURE) }
            let clock = UITestClock(date: Date(timeIntervalSince1970: timestamp))
            return StoreBootstrap.open(storeURL: url, appVersion: version, clock: clock)
            #else
            exit(EXIT_FAILURE)
            #endif
        }
        #if DEBUG
        if (PerfHarness.paletteRuns() != nil || PerfHarness.statsRuns != nil) && debugStoreURL() == nil {
            print("perf harness: -TTStorePath is required; refusing to measure against the live store")
            exit(EXIT_FAILURE)
        }
        if PerfHarness.statsRuns != nil {
            return StoreBootstrap.open(storeURL: storeURL, appVersion: version, clock: PerfHarness.StatsClock())
        }
        #endif
        return StoreBootstrap.open(storeURL: storeURL, appVersion: version, clock: SystemTimeProvider())
    }

    #if DEBUG
    private static let temporaryTestStoreURL = FileManager.default.temporaryDirectory
        .appendingPathComponent("tt-test-\(UUID().uuidString)/store.sqlite")

    private static var isHostedTest: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    private struct UITestClock: TimeProvider {
        let date: Date
        func now() -> Date { date }
    }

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
