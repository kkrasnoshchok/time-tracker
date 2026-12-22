import Foundation
import Testing
@testable import TimeTrackerCore

/// Composer time controls (EXPERIENCE.md → Journal and composer): presets 15m / 30m / 1h / Whole gap,
/// ↑↓ ±5 min and ⇧↑↓ ±15 min in the time fields, the live duration and "was 14:00".
@MainActor
struct EntryComposerControlsTests {
    private let category = UUID()

    private func editor(_ start: Date, _ end: Date?, gap: Range<Date>? = nil) -> EntryEditor {
        EntryEditor(draft: EntryDraft(start: start, end: end, categoryID: category), gap: gap)
    }

    @Test func durationPresetsKeepTheStartAndSetTheEnd() {
        var composer = editor(at(11), at(11, 20), gap: at(11)..<at(11, 20))
        composer.apply(.minutes(30))
        #expect(composer.draft.start == at(11) && composer.draft.end == at(11, 30))
        composer.apply(.minutes(60))
        #expect(composer.draft.end == at(12))
        composer.apply(.minutes(15))
        #expect(composer.draft.end == at(11, 15))
        composer.apply(.wholeGap)
        #expect(composer.draft.start == at(11) && composer.draft.end == at(11, 20))
    }

    @Test func presetListAndAvailability() {
        #expect(EntryEditor.Preset.all.map(\.label) == ["15m", "30m", "1h", "Whole gap"])
        let plain = editor(at(9), at(10))
        #expect(plain.canApply(.minutes(15)))
        #expect(!plain.canApply(.wholeGap), "Whole gap needs a gap")
        let running = editor(at(9), nil, gap: at(8)..<at(9))
        #expect(!running.canApply(.minutes(15)), "a running entry has no end to set")
        #expect(!running.canApply(.wholeGap))
    }

    @Test func presetOnARunningDraftChangesNothing() {
        var running = editor(at(9), nil)
        running.apply(.minutes(30))
        #expect(running.draft.end == nil && running.draft.start == at(9))
    }

    @Test func nudgeMovesStartOrEndByMinutes() {
        var composer = editor(at(13), at(14))
        composer.nudge(.end, by: 5)
        composer.nudge(.end, by: 5)
        #expect(composer.draft.end == at(14, 10))
        composer.nudge(.start, by: -15)
        #expect(composer.draft.start == at(12, 45))
        #expect(EntryEditor.nudgeMinutes(shift: false) == 5)
        #expect(EntryEditor.nudgeMinutes(shift: true) == 15)
    }

    @Test func nudgeOnARunningEndIsIgnoredButTheStartMoves() {
        var running = editor(at(9), nil)
        running.nudge(.end, by: 5)
        #expect(running.draft.end == nil)
        running.nudge(.start, by: 5)
        #expect(running.draft.start == at(9, 5))
    }

    @Test func durationLabelAndPreviousValueForASavedEntry() throws {
        let store = try TimeStore.inMemory(time: TestTimeProvider(at(20)))
        let work = try store.addCategory(name: "Meetings", colorHex: "#0A84FF")
        let entry = try store.addEntry(span: TimeSpan(start: at(13), end: at(14)), category: work,
                                       title: "Team sync", notes: nil)
        var composer = EntryEditor(entry: entry)
        #expect(composer.previousValue(of: .end) == nil)
        composer.nudge(.end, by: 15)
        #expect(composer.durationLabel(now: at(20)) == "1 h 15 min")
        #expect(composer.previousValue(of: .end) == at(14))
        #expect(composer.previousValue(of: .start) == nil)
        #expect(composer.wasLabel(calendar: ReportCalendar(timeZone: .gmt)) == "was 14:00")
        #expect(EntryEditor(entry: entry).wasLabel(calendar: ReportCalendar(timeZone: .gmt)) == nil)
        #expect(composer.savedCategoryID == work.id)
        let running = editor(at(19, 30), nil)
        #expect(running.durationLabel(now: at(20)) == "30 min")
    }

    // MARK: Typed times (field-mono "HH:mm")

    @Test func typedStartKeepsItsDayAndTypedEndIsTheFirstMatchAtOrAfterTheStart() {
        let zone = ReportCalendar(timeZone: .gmt)
        var composer = editor(at(23), at(23, 30))
        let crossed = composer.setTime(.end, text: "01:15", calendar: zone)
        #expect(crossed && composer.draft.end == at(25, 15), "an end before the start clock is on the next day")
        let started = composer.setTime(.start, text: "9:05", calendar: zone)
        #expect(started && composer.draft.start == at(9, 5))
        let ended = composer.setTime(.end, text: "10:00", calendar: zone)
        #expect(ended && composer.draft.end == at(10))
    }

    @Test func malformedTypedTimeChangesNothing() {
        let zone = ReportCalendar(timeZone: .gmt)
        var composer = editor(at(9), at(10))
        for text in ["", "24:00", "9:60", "ab:cd", "930", "-1:00"] {
            let accepted = composer.setTime(.start, text: text, calendar: zone)
            #expect(!accepted, "\(text)")
        }
        var running = editor(at(9), nil)
        let runningEnd = running.setTime(.end, text: "10:00", calendar: zone)
        #expect(!runningEnd, "a running end stays empty")
        #expect(composer.draft.start == at(9) && running.draft.end == nil)
    }

    @Test func clockTextUsesTheReportZone() {
        let composer = editor(at(9, 5), at(10))
        #expect(composer.clockText(.start, calendar: ReportCalendar(timeZone: .gmt)) == "09:05")
        let plusTwo = ReportCalendar(timeZone: TimeZone(secondsFromGMT: 7_200) ?? .gmt)
        #expect(composer.clockText(.end, calendar: plusTwo) == "12:00")
        #expect(editor(at(9), nil).clockText(.end, calendar: plusTwo) == "now")
    }

    @Test func movingToAnotherDayKeepsClockAndDuration() {
        let zone = ReportCalendar(timeZone: .gmt)
        var composer = editor(at(23), at(25))
        composer.move(toDay: at(-20), calendar: zone)
        #expect(composer.draft.start == at(-1) && composer.draft.end == at(1))
    }
}
