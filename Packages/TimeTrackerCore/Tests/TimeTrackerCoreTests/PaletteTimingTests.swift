import Foundation
import Testing
@testable import TimeTrackerCore

struct PaletteTimingTests {
    private let sync = PaletteEntryRef(label: "Team sync", start: at(13), end: at(14))
    private let utc = TimeZone(identifier: "UTC")!

    @Test func startInsideAFinishedEntryIsBlockedWithTheEarliestFreeStart() {
        let issue = PaletteTiming.issue(start: at(13, 45), running: nil, finished: [sync])
        #expect(issue == .startsBeforePreviousEnd(start: at(13, 45), label: "Team sync", previousEnd: at(14)))
        #expect(issue?.earliestStart == at(14))
    }

    @Test func latestEndWinsWhenSeveralFinishedEntriesClash() {
        let early = PaletteEntryRef(label: "Inbox", start: at(12), end: at(13))
        let issue = PaletteTiming.issue(start: at(12, 30), running: nil, finished: [sync, early])
        #expect(issue?.earliestStart == at(14))
        if case .startsBeforePreviousEnd(_, let label, _) = issue { #expect(label == "Team sync") }
    }

    @Test func startAtThePreviousEndIsFree() {
        #expect(PaletteTiming.issue(start: at(14), running: nil, finished: [sync]) == nil)
    }

    @Test func startBeforeTheRunningEntryIsBlocked() {
        let running = PaletteEntryRef(label: "Reading", start: at(14, 10), end: nil)
        let issue = PaletteTiming.issue(start: at(14), running: running, finished: [sync])
        #expect(issue == .startsBeforeRunning(label: "Reading", runningStart: at(14, 10)))
        #expect(issue?.earliestStart == at(14, 10))
        #expect(PaletteTiming.issue(start: at(14, 10), running: running, finished: []) == nil)
    }

    @Test func messagesMatchTheExperienceContract() {
        let now = at(14, 25)
        #expect(PaletteText.message(for: .shiftTooLong("-15h"), now: now, timeZone: utc)
            == "Shift too long: -15h. Use up to -12h, or log it in the Journal ⌃⌥J.")
        #expect(PaletteText.message(
            for: .startsBeforePreviousEnd(start: at(13, 45), label: "Team sync", previousEnd: at(14)),
            now: now, timeZone: utc
        ) == "Starts at 13:45, before Team sync ended (14:00). Earliest start: -25m.")
        #expect(PaletteText.message(
            for: .startsBeforeRunning(label: "Reading", runningStart: at(14, 10)), now: now, timeZone: utc
        ) == "Starts before Reading started (14:10). Earliest: -15m.")
        #expect(PaletteText.message(for: .saveFailed, now: now, timeZone: utc)
            == "Couldn't start. Your text is kept.")
    }

    @Test func earliestShiftFormatsHoursAndNow() {
        let issue = PaletteIssue.startsBeforeRunning(label: "Reading", runningStart: at(12, 50))
        #expect(PaletteText.message(for: issue, now: at(14, 25, 59), timeZone: utc)
            == "Starts before Reading started (12:50). Earliest: -1h35m.")
        let recent = PaletteIssue.startsBeforeRunning(label: "Reading", runningStart: at(14, 25))
        #expect(PaletteText.message(for: recent, now: at(14, 25, 30), timeZone: utc)
            == "Starts before Reading started (14:25). Earliest: now.")
    }

    @Test func earliestHintNamesTheAltReturnTime() {
        let issue = PaletteIssue.startsBeforePreviousEnd(start: at(13, 45), label: "Team sync", previousEnd: at(14))
        #expect(PaletteText.earliestHint(for: issue, timeZone: utc) == "⌥↩ start at 14:00")
        #expect(PaletteText.earliestHint(for: .shiftTooLong("-15h"), timeZone: utc) == nil)
    }

    @Test func actionSummaryShowsTheParseBeforeReturn() {
        let now = at(14, 25)
        let plain = PaletteDraft(category: "Learning", chip: .activity, title: "Reading")
        #expect(PaletteText.summary(for: plain, now: now, timeZone: utc) == "Start Reading · now")
        let full = PaletteDraft(
            category: "Learning", chip: .activity, title: "Reading",
            shift: PaletteShift(token: "-15m", seconds: 900), note: "ch. 4"
        )
        #expect(PaletteText.summary(for: full, now: now, timeZone: utc)
            == "Start Reading · started 14:10 · 15m ago · with note")
        let untitled = PaletteDraft(category: "Writing", chip: .typed, title: nil)
        #expect(PaletteText.summary(for: untitled, now: now, timeZone: utc) == "Start Writing · now")
    }

    @Test func onlyAnAllRecentListGetsTheRecentHeading() {
        let draft = PaletteDraft(category: "Learning", chip: .activity, title: "Reading")
        #expect(PaletteText.isRecentList([PaletteItem(kind: .recent, draft: draft)]))
        #expect(!PaletteText.isRecentList([]))
        #expect(!PaletteText.isRecentList([PaletteItem(kind: .activity, draft: draft)]))
        #expect(PaletteText.optionTitle(for: PaletteItem(kind: .recent, draft: draft)) == "Reading")
    }

    @Test func optionTitlesNameTheCategory() {
        let ghost = PaletteDraft(category: "Deep work", chip: .ghost, title: "Gardening plan")
        #expect(PaletteText.optionTitle(for: PaletteItem(kind: .start, draft: ghost))
            == "Start “Gardening plan” in Deep work")
        let new = PaletteDraft(category: "Gardening", chip: .new, title: "plan")
        #expect(PaletteText.optionTitle(for: PaletteItem(kind: .newCategory(colorHex: "#111111"), draft: new))
            == "New category “Gardening”")
        let known = PaletteDraft(category: "Learning", chip: .activity, title: "Reading")
        #expect(PaletteText.optionTitle(for: PaletteItem(kind: .activity, draft: known)) == "Reading")
        let bare = PaletteDraft(category: "Writing", chip: .typed, title: nil)
        #expect(PaletteText.optionTitle(for: PaletteItem(kind: .start, draft: bare)) == "Start Writing")
    }
}

/// A moment with seconds on the reference day.
private func at(_ hour: Int, _ minute: Int, _ second: Int) -> Date {
    at(hour, minute).addingTimeInterval(TimeInterval(second))
}
