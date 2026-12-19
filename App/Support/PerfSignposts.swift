import OSLog

/// Local signpost intervals for OKR-2 and OKR-5 (AD-19). Every epic measures these same names; they stay on the
/// Mac (INV-12). Read them in Instruments (os_signpost, subsystem `dev.hesoyam.TimeTracker`, category `perf`).
@MainActor
enum PerfSignposts {
    static let signposter = OSSignposter(subsystem: "dev.hesoyam.TimeTracker", category: "perf")
    /// From the palette hotkey handler (`PaletteController.show`) to the focused input field.
    static let paletteOpen: StaticString = "palette.open"
    /// From a period change to the final numbers on screen. Emitted by the Stats screen (E05); defined here.
    static let statsPeriod: StaticString = "stats.period"

    private static var paletteOpenState: OSSignpostIntervalState?
    private static var paletteOpenStart: ContinuousClock.Instant?
    /// Called with each finished `palette.open` duration; the DEBUG perf harness listens here.
    static var onPaletteOpenEnd: ((Duration) -> Void)?

    /// A begin while an interval is still open (a show that never took focus) closes the stale one as
    /// "abandoned", so it never stretches into the next reading.
    static func beginPaletteOpen() {
        if let stale = paletteOpenState {
            signposter.endInterval(paletteOpen, stale, "abandoned")
        }
        paletteOpenState = signposter.beginInterval(paletteOpen)
        paletteOpenStart = .now
    }

    /// Idempotent: the first caller after a begin closes the interval.
    static func endPaletteOpen() {
        guard let state = paletteOpenState else { return }
        signposter.endInterval(paletteOpen, state)
        paletteOpenState = nil
        if let start = paletteOpenStart {
            onPaletteOpenEnd?(.now - start)
        }
        paletteOpenStart = nil
    }
}
