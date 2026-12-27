import Foundation

/// Day mode: the day strip selects one day, ←/→ move it and `T` returns to today (EXPERIENCE.md).
extension JournalViewModel {
    public func showReport(_ range: Range<Date>, category: UUID?, calendar: ReportCalendar) {
        adopt(calendar)
        let day = calendar.range(for: .day, containing: range.lowerBound)
        selectedDay = day == range ? range.lowerBound : nil
        isShowingReport = selectedDay == nil
        strip = nil
        filter = EntryFilter(category: category, from: range.lowerBound, to: range.upperBound)
    }

    public func setSearch(_ text: String) {
        var updated = filter
        updated.text = text
        if let selectedDay {
            let period: ReportCalendar.Period = text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? .day : .week
            let range = calendar.range(for: period, containing: selectedDay)
            updated.from = range?.lowerBound
            updated.to = range?.upperBound
        }
        filter = updated
    }

    /// Shows one day. A future day is ignored: the strip disables it.
    public func showDay(_ day: Date, calendar: ReportCalendar? = nil) {
        if let calendar { adopt(calendar) }
        guard let range = self.calendar.range(for: .day, containing: day),
              range.lowerBound <= store.time.now() else { return }
        isShowingReport = false
        selectedDay = range.lowerBound
        setSearch(filter.text)
    }

    public func showToday() {
        showDay(store.time.now())
    }

    /// `false` when there is no selected day or the move would reach a future day.
    @discardableResult
    public func moveDay(by step: Int) -> Bool {
        guard let selectedDay, let target = calendar.dayStart(-step, relativeTo: selectedDay),
              target <= store.time.now() else { return false }
        showDay(target)
        return true
    }

    /// `N`: today (or no selected day) gets the last hour ending now; a past day gets an hour after its last
    /// entry (09:00 on an empty day), clipped to that day.
    public func newEntryEditor(now: Date) -> EntryEditor {
        let today = calendar.dayStart(0, relativeTo: now)
        guard let selectedDay, selectedDay != today,
              let range = calendar.range(for: .day, containing: selectedDay) else {
            return EntryEditor(draft: .blank(now: now, categoryID: defaultCategoryID))
        }
        let lastEnd = groups.first { $0.day == selectedDay }?.entries.map(\.interval.upperBound).max()
        let start = lastEnd ?? calendar.time(9, 0, on: selectedDay) ?? range.lowerBound
        let end = min(start.addingTimeInterval(3600), range.upperBound)
        return EntryEditor(draft: EntryDraft(start: min(start, end), end: end, categoryID: defaultCategoryID))
    }

    /// The summary card for the selected day, or `nil` without a selected day or entries.
    public func summary(at now: Date) -> DaySummary? {
        guard let selectedDay, let group = groups.first(where: { $0.day == selectedDay }),
              !group.entries.isEmpty else { return nil }
        return DaySummary(day: group, isToday: selectedDay == calendar.dayStart(0, relativeTo: now), now: now)
    }

    /// The headline over the strip: "Wednesday, Dec 16" (English, INV-15).
    public var selectedDayTitle: String? {
        selectedDay.map { calendar.format($0, "EEEE, MMM d") }
    }

    /// "Nothing logged on Sunday, Dec 13" for an empty selected day (J3).
    public var emptyDayTitle: String? {
        selectedDayTitle.map { "Nothing logged on \($0)" }
    }

    func readStrip(request: UInt64) async {
        let now = store.time.now()
        guard !isShowingReport, let week = calendar.range(for: .week, containing: selectedDay ?? now) else { return }
        let read = try? await store.reader.period(
            from: week.lowerBound, to: week.upperBound, now: now, revision: store.revision
        )
        guard request == readRequest, !Task.isCancelled, let read else { return }
        strip = DayStrip.make(selected: selectedDay, entries: read.values, calendar: calendar, now: now)
    }
}
