import Foundation
import TimeTrackerCore

enum JournalTimelineID: Hashable {
    case entry(UUID)
    case gap(Range<Date>)
}

enum JournalTimelineRow: Identifiable {
    case entry(JournalDay.Row)
    case gap(Range<Date>)

    var id: JournalTimelineID {
        switch self {
        case .entry(let row): .entry(row.id)
        case .gap(let interval): .gap(interval)
        }
    }

    var start: Date {
        switch self {
        case .entry(let row): row.interval.lowerBound
        case .gap(let interval): interval.lowerBound
        }
    }
}
