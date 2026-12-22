import Foundation
import Testing
@testable import TimeTrackerCore

/// Day strip and summary card (EXPERIENCE.md → Journal and composer; DESIGN.md → Journal).
/// The reference day 2027-01-15 is a Friday in ISO week 2 (Mon Jan 11 – Sun Jan 17).
@MainActor
struct JournalDayStripTests {
    private let time = TestTimeProvider(at(14, 25))
    private let store: TimeStore
    private let admin: EntryCategory
    private let deep: EntryCategory
    private let meetings: EntryCategory
    private let learning: EntryCategory
    private let viewModel: JournalViewModel
    private let calendar = ReportCalendar(timeZone: .gmt)

    init() throws {
        store = try TimeStore.inMemory(time: time)
        admin = try store.addCategory(name: "Admin", colorHex: "#FFD60A")
        deep = try store.addCategory(name: "Deep work", colorHex: "#0A84FF")
        meetings = try store.addCategory(name: "Meetings", colorHex: "#BF5AF2")
        learning = try store.addCategory(name: "Learning", colorHex: "#30D158")
        viewModel = JournalViewModel(store: store, calendar: calendar)
    }

    private func add(_ start: Date, _ end: Date, _ category: EntryCategory, _ title: String) throws {
        try store.addEntry(span: TimeSpan(start: start, end: end), category: category, title: title, notes: nil)
    }

    /// The J1 mockup day: four categories, three gaps and a running timer since 14:10.
    private func seedMockupDay() throws {
        try add(at(9), at(9, 30), admin, "Inbox")
        try add(at(9, 30), at(11), deep, "Time tracker v2")
        try add(at(11, 20), at(12), meetings, "Team sync")
        try add(at(13), at(14), meetings, "Team sync")
        try store.startTimer(category: learning, title: "Reading", startedAt: at(14, 10))
    }

    @Test func showDayLimitsTheTimelineToThatDayAndKeepsGaps() async throws {
        try seedMockupDay()
        try add(at(-3), at(-2), deep, "Yesterday")
        viewModel.showDay(referenceMidnight)
        await viewModel.readEntries()
        #expect(viewModel.selectedDay == referenceMidnight)
        #expect(viewModel.selectedDayTitle == "Friday, Jan 15", "English headline whatever the system locale")
        #expect(viewModel.groups.map(\.day) == [referenceMidnight])
        #expect(viewModel.groups.first?.gaps.count == 3, "a day is not a filter: gaps stay (R07)")
        viewModel.filter.text = "sync"
        await viewModel.readEntries()
        #expect(viewModel.groups.first?.gaps.isEmpty == true, "search hides gaps")
    }

    @Test func summaryCardMatchesTheMockupDay() async throws {
        try seedMockupDay()
        viewModel.showDay(referenceMidnight)
        await viewModel.readEntries()
        let summary = try #require(viewModel.summary(at: time.current))
        #expect(summary.heading == "Today so far")
        #expect(summary.total == 14_100)
        #expect(summary.rows.map(\.name) == ["Meetings", "Deep work", "Admin", "Learning"])
        #expect(summary.rows.map(\.percent) == [43, 38, 13, 6])
        #expect(summary.facts(timeZone: .gmt) == [
            "First start 09:00", "Recording since 14:10", "3 untracked gaps · 1 h 30 min"
        ])
    }

    @Test func summaryOfAPastDayHasNoRecordingFactAndAPlainHeading() async throws {
        try add(at(-15), at(-14), deep, "Old")
        let yesterday = try #require(calendar.dayStart(1, relativeTo: at(12)))
        viewModel.showDay(yesterday)
        await viewModel.readEntries()
        let summary = try #require(viewModel.summary(at: time.current))
        #expect(summary.heading == "Total")
        #expect(summary.facts(timeZone: .gmt) == ["First start 09:00"])
        #expect(summary.rows.map(\.percent) == [100])
    }

    @Test func summaryIsNilForAnEmptyDayAndTheEmptyStateNamesTheDay() async throws {
        let sunday = referenceMidnight.addingTimeInterval(-5 * 86_400)
        viewModel.showDay(sunday)
        await viewModel.readEntries()
        #expect(viewModel.summary(at: time.current) == nil)
        #expect(viewModel.emptyDayTitle == "Nothing logged on Sunday, Jan 10")
    }

    @Test func stripShowsTheSevenDaysOfTheSelectedWeek() async throws {
        try seedMockupDay()
        try add(at(-15), at(-13), deep, "Thursday")
        viewModel.showDay(referenceMidnight)
        await viewModel.readEntries()
        let strip = try #require(viewModel.strip)
        #expect(strip.title == "Week 2 · Jan 11 – 17")
        #expect(strip.days.map(\.weekday) == ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"])
        #expect(strip.days.map(\.number) == ["11", "12", "13", "14", "15", "16", "17"])
        #expect(strip.days.map(\.isToday) == [false, false, false, false, true, false, false])
        #expect(strip.days.map(\.isFuture) == [false, false, false, false, false, true, true])
        #expect(strip.days.map(\.isSelected) == [false, false, false, false, true, false, false])
        let friday = strip.days[4]
        #expect(friday.segments.map(\.categoryID) == [admin.id, deep.id, meetings.id, learning.id],
                "segments follow the day's order of first use")
        #expect(friday.segments.map(\.seconds) == [1_800, 5_400, 6_000, 900])
        #expect(strip.days[3].segments.map(\.seconds) == [7_200])
        #expect(strip.longestDay == 14_100)
    }

    @Test func arrowsMoveADayButNeverIntoTheFutureAndTJumpsToToday() async throws {
        viewModel.showDay(referenceMidnight)
        #expect(!viewModel.moveDay(by: 1), "tomorrow is disabled")
        #expect(viewModel.selectedDay == referenceMidnight)
        #expect(viewModel.moveDay(by: -1))
        #expect(viewModel.selectedDay == referenceMidnight.addingTimeInterval(-86_400))
        #expect(viewModel.moveDay(by: -5))
        #expect(viewModel.selectedDay == referenceMidnight.addingTimeInterval(-6 * 86_400))
        await viewModel.readEntries()
        #expect(viewModel.strip?.title == "Week 1 · Jan 4 – 10", "moving across weeks moves the strip")
        viewModel.showToday()
        #expect(viewModel.selectedDay == referenceMidnight)
    }

    @Test func singleDayFromStatsKeepsDateNavigationAndCategory() async throws {
        let wednesday = try #require(calendar.range(for: .day, containing: at(-48)))
        try add(at(-39), at(-38), deep, "Wednesday entry")
        viewModel.showReport(wednesday, category: deep.id, calendar: calendar)
        await viewModel.readEntries()

        #expect(viewModel.selectedDay == wednesday.lowerBound)
        #expect(viewModel.strip?.days.first(where: \.isSelected)?.day == wednesday.lowerBound)
        #expect(viewModel.filter.category == deep.id)
        #expect(viewModel.groups.map(\.day) == [wednesday.lowerBound])
        #expect(viewModel.moveDay(by: 1))
        #expect(viewModel.selectedDay == wednesday.upperBound)
        viewModel.showToday()
        #expect(viewModel.selectedDay == referenceMidnight)
    }

    @Test func multiDayFromStatsKeepsTheWholeRangeAndCategory() async throws {
        let week = try #require(calendar.range(for: .week, containing: referenceMidnight))
        viewModel.showReport(week, category: deep.id, calendar: calendar)
        await viewModel.readEntries()

        #expect(viewModel.selectedDay == nil)
        #expect(viewModel.strip == nil)
        #expect(viewModel.filter.from == week.lowerBound)
        #expect(viewModel.filter.to == week.upperBound)
        #expect(viewModel.filter.category == deep.id)
    }

    @Test func aFutureDayCannotBeSelected() {
        viewModel.showDay(referenceMidnight.addingTimeInterval(86_400))
        #expect(viewModel.selectedDay == nil)
    }

    @Test func aPeriodModeClearsTheSelectedDay() async throws {
        viewModel.showDay(referenceMidnight)
        viewModel.updatePeriod(daysBefore: 6, calendar: calendar)
        #expect(viewModel.selectedDay == nil)
        await viewModel.readEntries()
        #expect(viewModel.summary(at: time.current) == nil)
        #expect(viewModel.strip?.days.allSatisfy { !$0.isSelected } == true)
    }

    // MARK: N on a day

    @Test func newEntryOnTodayIsTheLastHourAndOnAPastDayFollowsItsLastEntry() async throws {
        try add(at(-15), at(-14), deep, "Old")
        viewModel.showDay(referenceMidnight)
        await viewModel.readEntries()
        let today = viewModel.newEntryEditor(now: time.current)
        #expect(today.draft.start == at(13, 25) && today.draft.end == at(14, 25))
        #expect(today.draft.categoryID == admin.id)

        #expect(viewModel.moveDay(by: -1))
        await viewModel.readEntries()
        let past = viewModel.newEntryEditor(now: time.current)
        #expect(past.draft.start == at(-14) && past.draft.end == at(-13), "an hour after the day's last entry")

        #expect(viewModel.moveDay(by: -1))
        await viewModel.readEntries()
        let empty = viewModel.newEntryEditor(now: time.current)
        #expect(empty.draft.start == at(-39) && empty.draft.end == at(-38), "09:00 on a day without entries")
    }

    @Test func newEntryNearMidnightStaysInsideThePastDay() async throws {
        try add(at(-2, 30), at(-1, 10), deep, "Late")
        viewModel.showDay(referenceMidnight.addingTimeInterval(-86_400))
        await viewModel.readEntries()
        let late = viewModel.newEntryEditor(now: time.current)
        #expect(late.draft.start == at(-1, 10))
        #expect(late.draft.end == referenceMidnight, "clipped to the end of that day")
    }
}
