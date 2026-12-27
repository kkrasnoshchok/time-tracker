import Foundation
import Testing
@testable import TimeTracker

/// Spike 1.3: DEBUG-only launch arguments that keep measurements away from the live store (INV-12).
@MainActor
struct DebugLaunchArgumentsTests {
    @Test func storePathArgumentGivesThatFile() {
        let url = AppEnvironment.debugStoreURL(arguments: ["TimeTracker", "-TTStorePath", "/tmp/perf/store.sqlite"])
        #expect(url?.path == "/tmp/perf/store.sqlite")
    }

    @Test func withoutTheArgumentTheLiveStoreIsUsed() {
        #expect(AppEnvironment.debugStoreURL(arguments: ["TimeTracker"]) == nil)
        #expect(AppEnvironment.debugStoreURL(arguments: ["TimeTracker", "-TTStorePath"]) == nil)
    }

    @Test func paletteRunCountIsReadFromItsArgument() {
        #expect(PerfHarness.paletteRuns(arguments: ["TimeTracker", "-TTPerfPaletteRuns", "50"]) == 50)
        #expect(PerfHarness.paletteRuns(arguments: ["TimeTracker", "-TTPerfPaletteRuns", "x"]) == nil)
        #expect(PerfHarness.paletteRuns(arguments: ["TimeTracker"]) == nil)
        #expect(PerfHarness.paletteRuns(arguments: ["TimeTracker", "-TTPerfPaletteRuns", "0"]) == nil)
        #expect(PerfHarness.paletteRuns(arguments: ["TimeTracker", "-TTPerfPaletteRuns", "-3"]) == nil)
    }
}
