import Foundation
import Testing
@testable import TimeTracker

struct PopoverTextTests {
    @Test func idleHintNamesThePaletteHotkey() {
        #expect(PopoverText.idleHint(paletteShortcut: "⌃⌥T") == "Start a timer ⌃⌥T")
    }

    @Test func idleHintWithoutShortcutPointsToSettings() {
        #expect(PopoverText.idleHint(paletteShortcut: nil) == "The palette hotkey is not set. Set it in Settings.")
        #expect(PopoverText.idleHint(paletteShortcut: "") == "The palette hotkey is not set. Set it in Settings.")
    }

    @Test func missingCategoryFallsBackToPlaceholder() {
        #expect(PopoverText.categoryName(nil) == "No category")
        #expect(PopoverText.categoryName("") == "No category")
        #expect(PopoverText.categoryName("Работа") == "Работа")
    }

    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func runningUnderEightHoursHasNoLongNote() {
        let now = start.addingTimeInterval(7 * 3600 + 59 * 60)
        #expect(PopoverText.longNote(start: start, now: now) == nil)
    }

    @Test func runningEightHoursGetsLongNote() {
        let now = start.addingTimeInterval(8 * 3600)
        #expect(PopoverText.longNote(start: start, now: now) == "long")
    }

    @Test func runningAcrossMidnightKeepsLongNote() {
        let now = start.addingTimeInterval(26 * 3600)
        #expect(PopoverText.longNote(start: start, now: now) == "long")
    }

    @Test func elapsedAccessibilityLabelAddsLongNoteOnlyWhenLong() {
        #expect(PopoverText.elapsedAccessibilityLabel(elapsed: 5400, isLong: false) == "1 h 30 min 0 s")
        #expect(PopoverText.elapsedAccessibilityLabel(elapsed: 30_000, isLong: true) == "8 h 20 min 0 s, long")
    }

    @Test func sinceShowsTheStartClockInTheGivenZone() {
        let start = Date(timeIntervalSince1970: 1_797_430_200) // 2026-12-16 14:10 UTC
        #expect(PopoverText.since(start, timeZone: .gmt) == "since 14:10")
        #expect(PopoverText.since(start, timeZone: TimeZone(identifier: "Europe/Warsaw")!) == "since 15:10")
    }

    @Test func todayLineUsesTheCompactTotal() {
        #expect(PopoverText.today(15_600) == "4h 20m")
    }
}
