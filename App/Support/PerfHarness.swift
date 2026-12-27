#if DEBUG
import AppKit
import Foundation
import TimeTrackerCore

/// DEBUG builds only: `-TTPerfPaletteRuns 50` opens and closes the palette that many times after launch, records
/// each `palette.open` interval, prints the samples and p95, writes them to `-TTPerfOut <file>` if given, and quits.
/// The span starts in the same `show()` the hotkey handler calls, so the reading equals the signpost (AD-19).
/// `settledMs` is the time until the main actor is free again after the span (rendering that follows focus).
/// AppEnvironment requires `-TTStorePath` before opening a store for the harness (INV-12).
@MainActor
enum PerfHarness {
    static let warmUpRuns = 5

    static let timeout = Duration.seconds(10)

    /// A positive run count, or nil.
    static func paletteRuns(arguments: [String] = ProcessInfo.processInfo.arguments) -> Int? {
        value(after: "-TTPerfPaletteRuns", in: arguments).flatMap(Int.init).flatMap { $0 > 0 ? $0 : nil }
    }

    static var statsRuns: Int? {
        value(after: "-TTPerfStatsRuns", in: ProcessInfo.processInfo.arguments)
            .flatMap(Int.init).flatMap { $0 > 0 ? $0 : nil }
    }

    struct StatsClock: TimeProvider {
        func now() -> Date { Date(timeIntervalSince1970: 1_796_083_200) }
    }

    static func reportStats(_ samples: [Double], timeouts: Int) {
        write([
            "span": "stats.period", "runs": samples.count, "warmUp": warmUpRuns, "timeouts": timeouts,
            "samplesMs": samples, "p95Ms": Percentile.nearestRank(95, of: samples) ?? 0,
            "medianMs": Percentile.nearestRank(50, of: samples) ?? 0, "maxMs": samples.max() ?? 0
        ])
    }

    static func start(runs: Int, palette: PaletteController) {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            var spans: [Double] = [], settled: [Double] = []
            var timeouts = 0
            for run in 0..<(warmUpRuns + runs) {
                let clock = ContinuousClock()
                let shown = clock.now
                let duration = await openOnce(palette)
                let idle = clock.now - shown
                palette.hide()
                if duration == nil { timeouts += 1 }
                if run >= warmUpRuns {
                    spans.append(milliseconds(duration ?? timeout))
                    settled.append(milliseconds(idle))
                }
                try? await Task.sleep(for: .milliseconds(300))
            }
            report(spans: spans, settled: settled, timeouts: timeouts)
            NSApp.terminate(nil)
        }
    }

    /// The `palette.open` duration, or nil when the field did not take focus within `timeout`.
    private static func openOnce(_ palette: PaletteController) async -> Duration? {
        await withCheckedContinuation { continuation in
            var finished = false
            PerfSignposts.onPaletteOpenEnd = { duration in
                guard !finished else { return }
                finished = true
                PerfSignposts.onPaletteOpenEnd = nil
                continuation.resume(returning: duration)
            }
            palette.show()
            Task { @MainActor in
                try? await Task.sleep(for: timeout)
                guard !finished else { return }
                finished = true
                PerfSignposts.onPaletteOpenEnd = nil
                PerfSignposts.endPaletteOpen()
                continuation.resume(returning: nil)
            }
        }
    }

    private static func milliseconds(_ duration: Duration) -> Double {
        duration / .microseconds(1) / 1_000
    }

    private static func report(spans: [Double], settled: [Double], timeouts: Int) {
        let rounded = { (values: [Double]) in values.map { ($0 * 10).rounded() / 10 } }
        let summary: [String: Any] = [
            "span": "palette.open", "runs": spans.count, "warmUp": warmUpRuns, "timeouts": timeouts,
            "samplesMs": rounded(spans), "p95Ms": Percentile.nearestRank(95, of: spans) ?? 0,
            "medianMs": Percentile.nearestRank(50, of: spans) ?? 0,
            "settledSamplesMs": rounded(settled), "settledP95Ms": Percentile.nearestRank(95, of: settled) ?? 0
        ]
        write(summary)
    }

    private static func write(_ summary: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: summary, options: [.sortedKeys]) else { return }
        print(String(bytes: data, encoding: .utf8) ?? "")
        if let path = value(after: "-TTPerfOut", in: ProcessInfo.processInfo.arguments) {
            try? data.write(to: URL(fileURLWithPath: path))
        }
    }

    private static func value(after flag: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }
}
#endif
