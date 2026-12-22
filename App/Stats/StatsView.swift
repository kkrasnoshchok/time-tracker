import SwiftUI
import TimeTrackerCore
import OSLog

struct StatsView: View {
    @Bindable var stats: StatsViewModel
    let model: AppModel
    let openJournal: (Range<Date>, UUID?) -> Void
    @State private var showsTable = false
    @FocusState private var keyboardFocus: Bool
    @State private var measuredRange: Range<Date>?
    @State private var interval: OSSignpostIntervalState?
    #if DEBUG
    @State private var visibleRange: Range<Date>?
    @State private var finishedAt: ContinuousClock.Instant?
    #endif

    var body: some View {
        let request = stats.request(now: model.now, isTiming: model.running != nil)
        ScrollView {
            VStack(alignment: .leading, spacing: Space.x5) {
                header(request)
                if let request {
                    if stats.failedRequest == request {
                        ErrorStrip("Could not load statistics.", action: ("Retry", {
                            Task { await stats.load(request) }
                        }))
                        .onAppear { endMeasurement("failed") }
                    } else if let comparison = stats.comparison, comparison.selected.range == request.range {
                        StatsBreakdown(
                            comparison: comparison, calendar: stats.calendar, now: model.now,
                            showsTable: showsTable, openJournal: openJournal, onToggleTable: { showsTable.toggle() },
                            hero: { summary(comparison) }
                        )
                        .id(request.range)
                        .onAppear {
                            endMeasurement("displayed")
                            #if DEBUG
                            visibleRange = request.range
                            finishedAt = .now
                            #endif
                        }
                    } else {
                        ProgressView("Loading statistics…")
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.horizontal, Space.x6)
            .padding(.top, Space.x5)
            .padding(.bottom, Space.x6)
        }
        .background(Color.surfaceCanvas)
        .focusable()
        .focused($keyboardFocus)
        .focusEffectDisabled()
        .onAppear { keyboardFocus = true }
        .onKeyPress(.leftArrow) { stats.previous(now: model.now); return .handled }
        .onKeyPress(.rightArrow) { stats.next(now: model.now); return .handled }
        .onKeyPress("d") { stats.period = .day; return .handled }
        .onKeyPress("w") { stats.period = .week; return .handled }
        .onKeyPress("m") { stats.period = .month; return .handled }
        .onKeyPress("t") { showsTable.toggle(); return .handled }
        .task(id: request) {
            guard let request else { return }
            if request.range != measuredRange {
                endMeasurement("abandoned")
                measuredRange = request.range
                interval = PerfSignposts.signposter.beginInterval(PerfSignposts.statsPeriod)
            }
            await stats.load(request)
        }
        .onDisappear {
            endMeasurement("abandoned")
            measuredRange = nil
        }
        #if DEBUG
        .task {
            if let runs = PerfHarness.statsRuns { await measurePeriods(runs: runs) }
        }
        #endif
    }

    /// Mockup S1: micro eyebrow and display headline on the left; previous/next and Day · Week · Month on the right.
    private func header(_ request: StatsViewModel.Request?) -> some View {
        HStack(alignment: .bottom, spacing: Space.x3) {
            if let request {
                let headline = stats.calendar.headline(for: stats.period, range: request.range)
                VStack(alignment: .leading, spacing: Space.x1) {
                    Text(headline.eyebrow)
                        .typeRole(.micro)
                        .textCase(.uppercase)
                        .foregroundStyle(Color.textTertiary)
                    Text(headline.title)
                        .typeRole(.display)
                        .foregroundStyle(Color.textPrimary)
                        .tabularFigures()
                        .accessibilityAddTraits(.isHeader)
                }
            }
            Spacer()
            HStack(spacing: Space.x2) {
                Button { stats.previous(now: model.now) } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel("Previous period")
                Button { stats.next(now: model.now) } label: { Image(systemName: "chevron.right") }
                    .accessibilityLabel("Next period")
                    .disabled(!stats.canAdvance(now: model.now))
            }
            .buttonStyle(.secondary)
            PeriodSegment(selection: $stats.period)
        }
    }

    private func endMeasurement(_ status: String) {
        guard let interval else { return }
        PerfSignposts.signposter.endInterval(PerfSignposts.statsPeriod, interval, "\(status)")
        self.interval = nil
    }

    /// Hero of the chart card (mockup S1): total with small units, "so far", the comparison pill, progress.
    private func summary(_ comparison: StatsComparison) -> some View {
        VStack(alignment: .leading, spacing: Space.x2) {
            HStack(alignment: .center, spacing: Space.x4) {
                HeroTotal(total: comparison.selected.total)
                if comparison.isInProgress { SoFarBadge() }
                Text(comparisonLabel(comparison))
                    .typeRole(.caption)
                    .fixedSize(horizontal: false, vertical: true)
                    .foregroundStyle(Color.textSecondary)
                    .tabularFigures()
                    .padding(.horizontal, Space.x3)
                    .padding(.vertical, Space.x1)
                    .overlay(Capsule().strokeBorder(Color.borderGhost, lineWidth: 1))
            }
            if comparison.isInProgress, let progress = stats.progress(now: model.now) {
                Text("\(stats.period.name) in progress · day \(progress.day) of \(progress.length)")
                    .typeRole(.caption)
                    .foregroundStyle(Color.textTertiary)
                    .tabularFigures()
            }
            if comparison.selected.total == 0 {
                Text("No time in this period")
                    .typeRole(.body)
                    .foregroundStyle(Color.textSecondary)
                Button("Open Journal") { openJournal(comparison.selected.range, nil) }
                    .buttonStyle(.secondary)
            }
        }
        .foregroundStyle(Color.textPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func comparisonLabel(_ comparison: StatsComparison) -> String {
        let difference = comparison.difference
        let sign = difference > 0 ? "+" : difference < 0 ? "−" : ""
        let magnitude = abs(difference)
        let duration = magnitude > 0 && magnitude < 60 ? "<1m" : DurationFormat.compact(magnitude)
        let range = stats.calendar.headline(for: stats.period, range: comparison.previous.range).title
        if let change = comparison.relativeChange {
            let percent = change.formatted(.percent
                .locale(Locale(identifier: "en_US"))
                .precision(.fractionLength(0))
                .sign(strategy: .always(includingZero: false)))
            let baseline = DurationFormat.compact(comparison.previous.total)
            return "\(sign)\(duration) vs full \(range) (\(baseline), \(percent))"
        }
        return "No time in full \(range) to compare · \(sign)\(duration)"
    }
}

#if DEBUG
private extension StatsView {
    func measurePeriods(runs: Int) async {
        stats.period = .month
        stats.previous(now: model.now)
        var samples: [Double] = []
        var timeouts = 0
        for index in 0..<(PerfHarness.warmUpRuns + runs) {
            let start = ContinuousClock.now
            if index.isMultiple(of: 2) { stats.previous(now: model.now) } else { stats.next(now: model.now) }
            let expected = stats.request(now: model.now, isTiming: model.running != nil)?.range
            while visibleRange != expected || finishedAt.map({ $0 < start }) != false {
                if Task.isCancelled || ContinuousClock.now - start >= PerfHarness.timeout { break }
                do { try await Task.sleep(for: .milliseconds(5)) } catch { return }
            }
            let sample = visibleRange == expected ? finishedAt.flatMap { $0 >= start ? $0 - start : nil } : nil
            if sample == nil { timeouts += 1 }
            if index >= PerfHarness.warmUpRuns {
                samples.append((sample ?? PerfHarness.timeout) / .microseconds(1) / 1_000)
            }
        }
        PerfHarness.reportStats(samples, timeouts: timeouts)
        NSApp.terminate(nil)
    }
}
#endif

extension ReportCalendar.Period {
    var name: String {
        switch self {
        case .day: "Day"
        case .week: "Week"
        case .month: "Month"
        }
    }
}

/// Day · Week · Month with their keys (mockup `.seg`): sunken track, the selected segment raised.
private struct PeriodSegment: View {
    @Binding var selection: ReportCalendar.Period

    var body: some View {
        HStack(spacing: 2) {
            ForEach(ReportCalendar.Period.allCases, id: \.self) { period in
                Button { selection = period } label: {
                    HStack(spacing: Space.x2) {
                        Text(period.name)
                        KeyHint(keys: period.key)
                    }
                }
                .buttonStyle(SegmentButtonStyle(isOn: selection == period))
                .accessibilityLabel(period.name)
                .accessibilityAddTraits(selection == period ? .isSelected : [])
            }
        }
        .padding(2)
        .background(Color.surfaceInset, in: RoundedRectangle(cornerRadius: Radius.button, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
            .strokeBorder(Color.hairline, lineWidth: 1))
    }
}

private extension ReportCalendar.Period {
    var key: String {
        switch self {
        case .day: "D"
        case .week: "W"
        case .month: "M"
        }
    }
}

/// "16h 25m": Light 44 pt numbers with 20 pt units in ink-3 (DESIGN.md, Typography rules).
private struct HeroTotal: View {
    let total: TimeInterval

    var body: some View {
        let parts = DurationFormat.compact(total).split(separator: " ")
        HStack(alignment: .firstTextBaseline, spacing: Space.x1) {
            ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(part.dropLast()).typeRole(.timerDisplay).foregroundStyle(Color.textPrimary)
                    Text(part.suffix(1)).typeRole(.paletteInput).foregroundStyle(Color.textTertiary)
                }
            }
        }
        .tabularFigures()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(DurationFormat.short(total))
    }
}

private struct SoFarBadge: View {
    var body: some View {
        Text("so far")
            .typeRole(.micro)
            .textCase(.uppercase)
            .foregroundStyle(Color.accentText)
            .padding(.horizontal, Space.x2)
            .padding(.vertical, Space.x1)
            .background(Color.accentSoft, in: Capsule())
    }
}
