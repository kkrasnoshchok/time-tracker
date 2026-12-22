import Foundation

extension ReportCalendar {
    /// Stats headline (mockup S1): a micro eyebrow and a short title, e.g. "Week 51" over "Dec 14 – 20".
    public struct Headline: Equatable, Sendable {
        public let eyebrow: String
        public let title: String
    }

    public func headline(for period: Period, range: Range<Date>) -> Headline {
        let first = range.lowerBound
        let last = range.upperBound.addingTimeInterval(-1)
        switch period {
        case .day:
            return Headline(eyebrow: format(first, "EEEE"), title: format(first, "MMM d, yyyy"))
        case .month:
            return Headline(eyebrow: "Month", title: format(first, "MMMM yyyy"))
        case .week:
            let end: String
            if format(first, "yyyy") != format(last, "yyyy") {
                end = format(last, "MMM d, yyyy")
            } else if isSameMonth(first, last) {
                end = format(last, "d")
            } else {
                end = format(last, "MMM d")
            }
            return Headline(eyebrow: "Week \(weekOfYear(first))", title: "\(format(first, "MMM d")) – \(end)")
        }
    }
}
