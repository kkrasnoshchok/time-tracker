import Foundation

/// Gregorian report dates in an explicitly selected time zone.
public struct ReportCalendar: Sendable {
    public enum Period: Sendable {
        case day
        case week
        case month
    }

    private let calendar: Calendar

    public init(timeZone: TimeZone) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        self.calendar = calendar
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
