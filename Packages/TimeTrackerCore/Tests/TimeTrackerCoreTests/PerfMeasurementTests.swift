import CoreData
import Foundation
import SwiftData
import Testing
@testable import TimeTrackerCore

extension Testing.Tag {
    /// Timing runs on the 50k synthetic store; skipped unless `TT_PERF=1` (AD-19).
    @Testing.Tag static var perf: Self
}

/// Spike 1.3 (E01a): Core-level timings of the AD-19 method. Run with
/// `TT_PERF=1 swift test -c release -Xswiftc -enable-testing --package-path Packages/TimeTrackerCore --filter Perf`.
/// `TT_SYNTHETIC_STORE_OUT=<dir>` also keeps a copy of the 50k store for the app-level `palette.open` reading.
@Suite(.tags(.perf), .serialized, .enabled(if: ProcessInfo.processInfo.environment["TT_PERF"] == "1"))
@MainActor
struct PerfMeasurementTests {
    static let runs = 50
    static let warmUp = 5
    /// Month of November 2026 in UTC, the month before `SyntheticStore.referenceNow`.
    static let monthStart = Date(timeIntervalSince1970: 1_793_491_200)

    // E01A-REQ-14, E01A-REQ-17, E01A-REQ-18
    @Test func monthFetchP95On50kEntries() async throws {
        let temp = try TempDirectory()
        let storeURL = temp.url.appendingPathComponent("store.sqlite")
        let time = TestTimeProvider(SyntheticStore.referenceNow)
        let clock = ContinuousClock()
        let buildStart = clock.now
        let summary = try SyntheticStore.build(
            count: SyntheticStore.perfEntryCount, seed: SyntheticStore.defaultSeed, time: time,
            into: try TimeStore.makeContainer(storeURL: storeURL)
        )
        print("perf.build entries=\(summary.count) first=\(summary.firstID) last=\(summary.lastID) "
            + "took=\(clock.now - buildStart)")
        if let out = ProcessInfo.processInfo.environment["TT_SYNTHETIC_STORE_OUT"] {
            let folder = URL(fileURLWithPath: out, isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let target = folder.appendingPathComponent("store.sqlite")
            try? FileManager.default.removeItem(at: target)
            try SQLiteSnapshot.vacuumInto(from: storeURL, to: target)
        }

        let container = try TimeStore.makeContainer(storeURL: storeURL)
        let store = TimeStore(container: container, time: time)
        let monthEnd = Calendar.utc.date(byAdding: .month, value: 1, to: Self.monthStart) ?? Self.monthStart
        var count = 0

        let reader = store.reader
        let revision = store.revision
        let period = try await measure {
            count = try await reader.period(
                from: Self.monthStart, to: monthEnd, now: SyntheticStore.referenceNow, revision: revision
            ).values.count
        }
        print("perf.month entries_in_month=\(count) runs=\(Self.runs)")
        print("perf.month.v2.reader p50=\(period.p50) p95=\(period.p95) max=\(period.max) ms")
        #expect(count > 500)

        let calendar = ReportCalendar(timeZone: Calendar.utc.timeZone)
        let stats = try await measure {
            let result = try await #require(reader.stats(
                for: .month, containing: Self.monthStart, calendar: calendar,
                now: SyntheticStore.referenceNow, revision: revision
            ))
            #expect(result.selected.dailyTotals(calendar: calendar).count == 30)
            #expect(result.selected.total > 0)
        }
        print("perf.stats.month.core p50=\(stats.p50) p95=\(stats.p95) max=\(stats.max) ms")
    }

    // E01A-REQ-19 / OQ-22: a SwiftData `#Index` becomes a Core Data fetch index and adds no uniqueness constraint,
    // the one thing CloudKit model validation rejects here. The CloudKit load itself is probed outside the test
    // host (its background mirroring traps without a bundle id): see docs/v2/measurement.md, section OQ-22.
    @Test func indexBecomesAFetchIndexWithoutUniqueness() throws {
        let indexed = try #require(NSManagedObjectModel.makeManagedObjectModel(for: [IndexedProbe.self]))
        let entity = try #require(indexed.entitiesByName["IndexedProbe"])
        #expect(entity.indexes.map(\.name).count == 2)
        #expect(entity.uniquenessConstraints.isEmpty)
        #expect(entity.attributesByName.values.allSatisfy { $0.isOptional || $0.defaultValue != nil })

        let unique = try #require(NSManagedObjectModel.makeManagedObjectModel(for: [UniqueProbe.self]))
        #expect(unique.entitiesByName["UniqueProbe"]?.uniquenessConstraints.isEmpty == false)
    }

    private struct Timing {
        let p50: Int
        let p95: Int
        let max: Int
    }

    /// Warm-up runs, then `runs` timed runs; nearest-rank percentiles (`Percentile`), shown in whole ms.
    private func measure(_ body: () async throws -> Void) async throws -> Timing {
        let clock = ContinuousClock()
        for _ in 0..<Self.warmUp { try await body() }
        var samples: [Duration] = []
        for _ in 0..<Self.runs {
            let start = clock.now
            try await body()
            samples.append(clock.now - start)
        }
        let millis = samples.map { $0 / .microseconds(1) / 1_000 }
        func whole(_ value: Double?) -> Int { Int((value ?? 0).rounded(.up)) }
        return Timing(
            p50: whole(Percentile.nearestRank(50, of: millis)), p95: whole(Percentile.nearestRank(95, of: millis)),
            max: whole(millis.max())
        )
    }
}

extension Calendar {
    static var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? calendar.timeZone
        return calendar
    }
}

@Model
final class IndexedProbe {
    #Index<IndexedProbe>([\.start], [\.end])
    var start: Date = Date(timeIntervalSinceReferenceDate: 0)
    var end: Date?

    init() {}
}

@Model
final class UniqueProbe {
    #Unique<UniqueProbe>([\.key])
    var key: String = ""

    init() {}
}
