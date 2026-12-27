import Foundation
import Testing
@testable import TimeTrackerCore

/// Stats headline as in mockup S1: a micro eyebrow plus a short display title (feedback 2026-12-20, item 7).
struct PeriodHeadlineTests {
    private let calendar = ReportCalendar(timeZone: .gmt)

    private func range(_ period: ReportCalendar.Period, _ year: Int, _ month: Int, _ day: Int) -> Range<Date> {
        let date = Calendar(identifier: .gregorian).date(
            from: DateComponents(timeZone: .gmt, year: year, month: month, day: day, hour: 12))!
        return calendar.range(for: period, containing: date)!
    }

    @Test func weekShowsTheIsoWeekAndASharedMonth() {
        let headline = calendar.headline(for: .week, range: range(.week, 2026, 12, 16))
        #expect(headline.eyebrow == "Week 51")
        #expect(headline.title == "Dec 14 – 20")
    }

    @Test func weekAcrossMonthsNamesBothMonths() {
        #expect(calendar.headline(for: .week, range: range(.week, 2026, 12, 2)).title == "Nov 30 – Dec 6")
    }

    @Test func weekAcrossYearsNamesTheNewYear() {
        let headline = calendar.headline(for: .week, range: range(.week, 2026, 12, 30))
        #expect(headline.eyebrow == "Week 53")
        #expect(headline.title == "Dec 28 – Jan 3, 2027")
    }

    @Test func monthShowsMonthAndYear() {
        let headline = calendar.headline(for: .month, range: range(.month, 2026, 11, 10))
        #expect(headline.eyebrow == "Month")
        #expect(headline.title == "November 2026")
    }

    @Test func dayShowsWeekdayAndDate() {
        let headline = calendar.headline(for: .day, range: range(.day, 2026, 12, 16))
        #expect(headline.eyebrow == "Wednesday")
        #expect(headline.title == "Dec 16, 2026")
    }
}
