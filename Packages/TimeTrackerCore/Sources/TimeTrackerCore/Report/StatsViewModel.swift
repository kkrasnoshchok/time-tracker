import Foundation
import Observation

@MainActor
@Observable
public final class StatsViewModel {
    public struct Request: Hashable, Sendable {
        public let range: Range<Date>
        let period: ReportCalendar.Period
        let timeZone: TimeZone
        let revision: UInt64
        let runningMinute: Double?
    }

    public var period: ReportCalendar.Period = .week
    public private(set) var comparison: StatsComparison?
    public private(set) var failedRequest: Request?
    public private(set) var calendar: ReportCalendar

    private let store: TimeStore
    // A nil anchor follows the current period across local midnight.
    private var anchor: Date?

    public init(store: TimeStore, calendar: ReportCalendar) {
        self.store = store
        self.calendar = calendar
    }

    public func setCalendar(_ calendar: ReportCalendar) {
        guard self.calendar.timeZone != calendar.timeZone else { return }
        anchor = anchor.flatMap { self.calendar.dayContaining($0, in: calendar) }
        self.calendar = calendar
        comparison = nil
        failedRequest = nil
    }

    public func request(now: Date, isTiming: Bool) -> Request? {
        guard let range = selectedRange(now: now) else { return nil }
        return Request(range: range, period: period, timeZone: calendar.timeZone, revision: store.revision,
                       runningMinute: isTiming && range.contains(now)
                           ? floor(now.timeIntervalSinceReferenceDate / 60) : nil)
    }

    public func previous(now: Date) {
        anchor = selectedRange(now: now)?.lowerBound.addingTimeInterval(-1)
    }

    public func canAdvance(now: Date) -> Bool {
        selectedRange(now: now).map { $0.upperBound <= now } ?? false
    }

    public func next(now: Date) {
        guard let end = selectedRange(now: now)?.upperBound, end <= now else { return }
        anchor = calendar.range(for: period, containing: end)?.contains(now) == true ? nil : end
    }

    public func progress(now: Date) -> (day: Int, length: Int)? {
        guard let range = selectedRange(now: now) else { return nil }
        return calendar.progress(in: range, now: now)
    }

    public func load(_ request: Request) async {
        let now = store.time.now()
        guard accepts(request, now: now) else { return }
        failedRequest = nil
        do {
            let result = try await store.reader.stats(
                for: request.period, containing: request.range.lowerBound, calendar: calendar,
                now: now, revision: request.revision
            )
            guard accepts(request, now: store.time.now()) else { return }
            comparison = result
            if result == nil { failedRequest = request }
        } catch {
            if accepts(request, now: store.time.now()) { failedRequest = request }
        }
    }

    private func selectedRange(now: Date) -> Range<Date>? {
        calendar.range(for: period, containing: anchor ?? now)
    }

    private func accepts(_ request: Request, now: Date) -> Bool {
        !Task.isCancelled && request.revision == store.revision && request.timeZone == calendar.timeZone
            && request.period == period && request.range == selectedRange(now: now)
    }
}
