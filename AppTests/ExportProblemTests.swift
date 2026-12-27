import Foundation
import Testing
@testable import TimeTracker

struct ExportProblemTests {
    private struct DiskFull: LocalizedError {
        var errorDescription: String? { "диск заполнен" }
    }

    @Test func messageNamesTheExportAndTheReason() {
        #expect(ExportProblem.message(DiskFull()) == "Couldn't export: диск заполнен")
    }

    @Test func messageFallsBackToTheSystemDescription() {
        let error = NSError(domain: "x", code: 1, userInfo: [NSLocalizedDescriptionKey: "no access"])
        #expect(ExportProblem.message(error) == "Couldn't export: no access")
    }
}
