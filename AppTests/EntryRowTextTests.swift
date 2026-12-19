import Testing
@testable import TimeTracker

struct EntryRowTextTests {
    @Test func finishedShortEntryReadsTitleCategoryDuration() {
        let label = EntryRowText.accessibilityLabel(
            title: "Отчёт", category: "Работа", duration: 5400, isLong: false, isRunning: false)
        #expect(label == "Отчёт, Работа, 1 h 30 min")
    }

    @Test func longEntryReadsNoteWithDuration() {
        let label = EntryRowText.accessibilityLabel(
            title: "Отчёт", category: "Работа", duration: 9 * 3600, isLong: true, isRunning: false)
        #expect(label == "Отчёт, Работа, 9 h, long")
    }

    @Test func runningEntryGetsRunningCue() {
        let label = EntryRowText.accessibilityLabel(
            title: nil, category: nil, duration: 600, isLong: false, isRunning: true)
        #expect(label == "Untitled, 10 min, running")
    }

    @Test func longRunningEntryReadsLongNoteBeforeRunningCue() {
        let label = EntryRowText.accessibilityLabel(
            title: "A", category: nil, duration: 9 * 3600, isLong: true, isRunning: true)
        #expect(label == "A, 9 h, long, running")
    }

    @Test func emptyCategoryIsSkipped() {
        let label = EntryRowText.accessibilityLabel(
            title: "A", category: "", duration: 60, isLong: false, isRunning: false)
        #expect(label == "A, 1 min")
    }
}
