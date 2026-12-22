import Foundation

/// Gregorian report dates in an explicitly selected time zone.
public struct ReportCalendar: Sendable {
    public enum Period: CaseIterable, Hashable, Sendable {
        case day
        case week
        case month
    }

    private let calendar: Calendar
    public var timeZone: TimeZone { calendar.timeZone }

    public init(timeZone: TimeZone) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        self.calendar = calendar
    }

    public func dayStart(_ daysBefore: Int, relativeTo date: Date) -> Date? {
        calendar.date(byAdding: .day, value: -daysBefore, to: date).map { calendar.startOfDay(for: $0) }
    }

    /// Interpret a selected historical day in another report zone.
    func dayContaining(_ date: Date, in target: Self) -> Date? {
        target.calendar.date(from: calendar.dateComponents([.year, .month, .day], from: date))
    }

    func progress(in range: Range<Date>, now: Date) -> (day: Int, length: Int)? {
        guard range.contains(now),
              let elapsed = calendar.dateComponents([.day], from: range.lowerBound,
                                                      to: calendar.startOfDay(for: now)).day,
              let length = calendar.dateComponents([.day], from: range.lowerBound, to: range.upperBound).day
        else { return nil }
        return (day: elapsed + 1, length: length)
    }

    /// ISO week number (Monday first, four-day first week).
    func weekOfYear(_ date: Date) -> Int {
        calendar.component(.weekOfYear, from: date)
    }

    /// English, fixed-format date text in the report zone, e.g. "EEE" → "Mon".
    public func format(_ date: Date, _ pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }

    /// The wall-clock time `hour:minute` on `day` in the report zone.
    func time(_ hour: Int, _ minute: Int, on day: Date) -> Date? {
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day)
    }

    func days(from: Date, to: Date) -> Int {
        calendar.dateComponents([.day], from: from, to: to).day ?? 0
    }

    func shift(_ date: Date, days: Int) -> Date? {
        calendar.date(byAdding: .day, value: days, to: date)
    }

    func isSameMonth(_ first: Date, _ second: Date) -> Bool {
        calendar.isDate(first, equalTo: second, toGranularity: .month)
    }

    public func range(for period: Period, containing date: Date) -> Range<Date>? {
        let component: Calendar.Component = switch period {
        case .day: .day
        case .week: .weekOfYear
        case .month: .month
        }

        return calendar.dateInterval(of: component, for: date).map { $0.start..<$0.end }
    }
}
