import Foundation
import TimeTrackerCore

/// Builds the one persistent `TimeStore` the whole app shares.
@MainActor
enum AppEnvironment {
    static func makeStore() -> TimeStore {
        if UITestMode.isActive {
            do {
                let store = try TimeStore.inMemory(time: SystemTimeProvider())
                seedDefaultCategoriesIfEmpty(store)
                return store
            } catch {
                fatalError("Cannot open the in-memory store: \(error)")
            }
        }
        do {
            let directory = try FileManager.default
                .url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
                .appendingPathComponent("TimeTracker", isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let container = try TimeStore.makeContainer(storeURL: directory.appendingPathComponent("store.sqlite"))
            let store = TimeStore(container: container, time: SystemTimeProvider())
            seedDefaultCategoriesIfEmpty(store)
            return store
        } catch {
            fatalError("Cannot open the time store: \(error)")
        }
    }

    /// First launch only: a few starter categories so the palette is usable immediately.
    static func seedDefaultCategoriesIfEmpty(_ store: TimeStore) {
        guard store.categories().isEmpty else { return }
        let defaults: [(String, CategoryTone)] = [("Работа", CategoryTone.slate), ("Учёба", .moss), ("Личное", .clay)]
        for (name, tone) in defaults {
            _ = try? store.addCategory(name: name, colorHex: tone.hex)
        }
    }
}
