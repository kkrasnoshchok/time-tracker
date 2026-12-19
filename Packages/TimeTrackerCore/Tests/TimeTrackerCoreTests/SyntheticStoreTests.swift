import Foundation
import SwiftData
import Testing
@testable import TimeTrackerCore

/// Spike 1.3 (E01a): the synthetic store is reproducible from its seed and clock (E01A-REQ-14, INV-3).
@Suite(.tags(.disk))
@MainActor
struct SyntheticStoreTests {
    @Test func sameSeedGivesTheSameStore() throws {
        let first = try build(seed: SyntheticStore.defaultSeed)
        let second = try build(seed: SyntheticStore.defaultSeed)

        #expect(first == second)
        #expect(first.count == 500)
    }

    // Pins the generator: a change of these UUIDs changes every recorded reading's dataset (AD-19).
    @Test func defaultSeedGivesTheRecordedStore() throws {
        let summary = try build(seed: SyntheticStore.defaultSeed)
        print("synthetic.golden first=\(summary.firstID) last=\(summary.lastID)")
        #expect(summary.firstID == UUID(uuidString: "B4F0864F-96D0-435D-9803-036066D17847"))
        #expect(summary.lastID == UUID(uuidString: "392380A0-E16E-4EA4-87F8-B414E303C20C"))
    }

    @Test func anotherSeedGivesAnotherStore() throws {
        #expect(try build(seed: 1).firstID != build(seed: 2).firstID)
    }

    @Test func entriesEndBeforeTheInjectedNowAndOnlyTheNewestRuns() throws {
        let temp = try TempDirectory()
        let container = try TimeStore.makeContainer(storeURL: temp.url.appendingPathComponent("store.sqlite"))
        let time = TestTimeProvider(SyntheticStore.referenceNow)
        try SyntheticStore.build(count: 200, seed: 7, time: time, into: container)

        let entries = try ModelContext(container).fetch(FetchDescriptor<TimeEntry>())
        #expect(entries.count == 200)
        #expect(entries.filter { $0.end == nil }.count == 1)
        #expect(entries.allSatisfy { $0.start <= time.now() && ($0.end ?? $0.start) <= time.now() })
        #expect(entries.allSatisfy { $0.category != nil })
    }

    private func build(seed: UInt64) throws -> SyntheticStore.Summary {
        let temp = try TempDirectory()
        let container = try TimeStore.makeContainer(storeURL: temp.url.appendingPathComponent("store.sqlite"))
        return try SyntheticStore.build(
            count: 500, seed: seed, time: TestTimeProvider(SyntheticStore.referenceNow), into: container
        )
    }
}
