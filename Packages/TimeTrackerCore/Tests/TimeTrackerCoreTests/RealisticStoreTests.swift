import Foundation
import SwiftData
import Testing
@testable import TimeTrackerCore

/// The realistic store for the author's Stats pass on a large, lifelike history (feedback 2026-12-20, item 6):
/// months of local working days, evenings and weekends, vacations, empty days and both DST changes.
@Suite(.tags(.disk))
@MainActor
struct RealisticStoreTests {
    /// 2026-12-20 14:00 in Warsaw.
    private let now = Date(timeIntervalSince1970: 1_797_771_600)
    private let zone = TimeZone(identifier: "Europe/Warsaw")!

    private func build(seed: UInt64 = 7, months: Int = 9, set: RealisticStore.CategorySet = .lifeAreas)
        throws -> (ModelContainer, RealisticStore.Summary) {
        let container = try TimeStore.makeContainer(storeURL: nil)
        let summary = try RealisticStore.build(
            months: months, seed: seed, set: set, timeZone: zone, time: TestTimeProvider(now), into: container
        )
        return (container, summary)
    }

    private func entries(_ container: ModelContainer) throws -> [TimeEntry] {
        try ModelContext(container).fetch(FetchDescriptor<TimeEntry>(sortBy: [SortDescriptor(\.start)]))
    }

    @Test func sameSeedGivesTheSameStore() throws {
        #expect(try build(seed: 3).1 == build(seed: 3).1)
        #expect(try build(seed: 3).1 != build(seed: 4).1)
    }

    @Test func coversTheMonthsWithManyEntriesAndOneRunningAtTheEnd() throws {
        let (container, summary) = try build()
        let all = try entries(container)
        #expect(summary.count == all.count)
        #expect(all.count > 2_000)
        let firstDay = Calendar.current.date(byAdding: .month, value: -9, to: now)!
        #expect(abs(all[0].start.timeIntervalSince(firstDay)) < 4 * 86_400)
        #expect(all.filter { $0.end == nil }.map(\.id) == [all.last!.id])
        #expect(all.allSatisfy { $0.start < now && ($0.end ?? $0.start) <= now })
    }

    @Test func entriesNeverOverlap() throws {
        let all = try entries(try build().0)
        for (previous, next) in zip(all, all.dropFirst()) {
            #expect(next.start >= previous.end!)
        }
    }

    @Test func someDaysHaveNoEntries() throws {
        let all = try entries(try build().0)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let days = Set(all.map { calendar.startOfDay(for: $0.start) })
        let span = calendar.dateComponents([.day], from: days.min()!, to: days.max()!).day! + 1
        let empty = span - days.count
        #expect(empty >= span / 20)
        #expect(empty <= span / 3)
    }

    /// Work starts in the local morning on both sides of each DST change, so the generator follows the
    /// wall clock (Europe/Warsaw switches on 2026-03-29 and 2026-10-25).
    @Test func workStartsInTheLocalMorningAcrossDaylightSavingChanges() throws {
        let all = try entries(try build().0)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let firstStarts = Dictionary(grouping: all) { calendar.startOfDay(for: $0.start) }
            .compactMapValues { $0.first { $0.category?.name == "Работа" }?.start }
        for (year, month, day) in [(2026, 3, 27), (2026, 3, 30), (2026, 10, 23), (2026, 10, 26)] {
            let date = calendar.date(from: DateComponents(year: year, month: month, day: day))!
            let start = try #require(firstStarts[date], "no work on \(year)-\(month)-\(day)")
            #expect((8...10).contains(calendar.component(.hour, from: start)))
        }
    }

    @Test(arguments: [RealisticStore.CategorySet.lifeAreas, .projects])
    func everyCategoryOfTheSetIsUsed(set: RealisticStore.CategorySet) throws {
        let (container, _) = try build(months: 3, set: set)
        let used = Set(try entries(container).compactMap { $0.category?.name })
        #expect(used == Set(set.categories.map(\.name)))
        #expect(try entries(container).allSatisfy { $0.activity?.category === $0.category })
    }
}

/// `TT_SEED_OUT=<dir>` writes the realistic store there for the app (`seed-and-run-stats.sh`).
/// Optional: `TT_SEED_MONTHS` (default 9), `TT_SEED_SET` (`a` life areas, `b` projects), `TT_SEED_TZ`.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["TT_SEED_OUT"] != nil))
@MainActor
struct RealisticStoreExport {
    @Test func writeRealisticStore() throws {
        let environment = ProcessInfo.processInfo.environment
        let folder = URL(fileURLWithPath: try #require(environment["TT_SEED_OUT"]), isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let months = environment["TT_SEED_MONTHS"].flatMap(Int.init) ?? 9
        let set: RealisticStore.CategorySet = environment["TT_SEED_SET"] == "b" ? .projects : .lifeAreas
        let zone = environment["TT_SEED_TZ"].flatMap(TimeZone.init(identifier:)) ?? .current
        let temp = try TempDirectory()
        let source = temp.url.appendingPathComponent("store.sqlite")
        // The real "now" is wanted here: the app opens the store with the system clock.
        let summary = try RealisticStore.build(
            months: months, seed: RealisticStore.defaultSeed, set: set, timeZone: zone,
            time: TestTimeProvider(Date.now), into: try TimeStore.makeContainer(storeURL: source)
        )
        let target = folder.appendingPathComponent("store.sqlite")
        try? FileManager.default.removeItem(at: target)
        try SQLiteSnapshot.vacuumInto(from: source, to: target)
        print("seed.realistic entries=\(summary.count) months=\(months) set=\(set) zone=\(zone.identifier) "
            + "out=\(target.path)")
    }
}
