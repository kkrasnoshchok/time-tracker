import Foundation
import Testing
import TimeTrackerCore
@testable import TimeTracker

@MainActor
struct StarterCategoriesTests {
    private struct FixedTime: TimeProvider {
        func now() -> Date { Date(timeIntervalSince1970: 1_800_000_000) }
    }

    @Test func emptyStoreGetsThreeStarterCategoriesWithTones() throws {
        let store = try TimeStore.inMemory(time: FixedTime())
        AppEnvironment.seedDefaultCategories(store)
        let categories = store.categories()
        #expect(categories.map(\.name) == ["Work", "Study", "Personal"])
        #expect(categories.map { CategoryTone(storedHex: $0.colorHex) } == [.slate, .meadow, .clay])
        #expect(categories.map(\.colorHex) == [CategoryTone.slate.hex, CategoryTone.meadow.hex, CategoryTone.clay.hex])
    }

    @Test func existingCategoriesAreLeftAlone() throws {
        let store = try TimeStore.inMemory(time: FixedTime())
        _ = try store.addCategory(name: "Своя", colorHex: CategoryTone.lilac.hex)
        AppEnvironment.seedDefaultCategories(store)
        #expect(store.categories().map(\.name) == ["Своя"])
    }
}
