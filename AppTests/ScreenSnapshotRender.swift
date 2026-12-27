import AppKit
import Foundation
import SwiftUI
import Testing
import TimeTrackerCore
@testable import TimeTracker

/// Renders the popover, Stats and the button set through a real `NSHostingView` (AppKit controls included)
/// in light and blue-black dark, for before/after comparisons of a visual pass. Runs only when
/// `TT_SNAPSHOT_DIR` is set, so the default test run writes nothing.
/// TS analogy: a Playwright screenshot job behind an env flag, but rendering components in-process.
@MainActor
struct ScreenSnapshotRender {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["TT_SNAPSHOT_DIR"] != nil))
    func renderScreensInBothThemes() async throws {
        let directory = URL(fileURLWithPath: try #require(ProcessInfo.processInfo.environment["TT_SNAPSHOT_DIR"]))
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let running = try SnapshotDay(running: true)
        let idle = try SnapshotDay(running: false)
        let calendar = ReportCalendar(timeZone: .gmt)
        let stats = StatsViewModel(store: running.store, calendar: calendar)
        if let request = stats.request(now: running.model.now, isTiming: true) { await stats.load(request) }
        let priorDay = try #require(calendar.dayStart(1, relativeTo: running.model.now))
        let report = try #require(calendar.range(for: .day, containing: priorDay))

        for (theme, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
            try await render(
                MenuBarContent(model: running.model, onTogglePalette: {}, request: PopoverRequest()),
                width: 340, appearance: appearance, to: directory.appendingPathComponent("popover-running-\(theme).png")
            )
            try await render(
                MenuBarContent(model: idle.model, onTogglePalette: {}, request: PopoverRequest()),
                width: 340, appearance: appearance, to: directory.appendingPathComponent("popover-idle-\(theme).png")
            )
            try await render(
                StatsView(stats: stats, model: running.model, openJournal: { _, _ in }),
                width: 960, height: 640, appearance: appearance,
                to: directory.appendingPathComponent("stats-week-\(theme).png")
            )
            let journal = JournalViewModel(store: running.store, calendar: calendar)
            journal.showReport(report, category: nil, calendar: calendar)
            await journal.readEntries()
            try await render(
                JournalEntriesView(
                    journal: journal, model: running.model, calendar: calendar,
                    reportRange: .constant(report), searchRequest: .constant(nil)
                ),
                width: 960, height: 640, appearance: appearance,
                to: directory.appendingPathComponent("entries-from-stats-\(theme).png")
            )
            try await render(
                CategoriesView(
                    journal: JournalViewModel(store: running.store, calendar: calendar),
                    model: running.model, calendar: calendar
                ),
                width: 960, height: 640, appearance: appearance,
                to: directory.appendingPathComponent("categories-\(theme).png")
            )
            try await render(
                SnapshotButtons(), width: 640, appearance: appearance,
                to: directory.appendingPathComponent("buttons-\(theme).png")
            )
        }
    }

    /// Hosts the view in an off-screen window, lets `.task` work settle, then draws it at 2x.
    private func render(
        _ view: some View, width: CGFloat, height: CGFloat? = nil, appearance: NSAppearance.Name, to url: URL
    ) async throws {
        let host = NSHostingView(rootView: view.environment(\.colorScheme, appearance == .darkAqua ? .dark : .light))
        let window = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: width, height: height ?? 800),
            styleMask: [.borderless], backing: .buffered, defer: false
        )
        window.appearance = NSAppearance(named: appearance)
        window.contentView = host
        // Tasks (`.task`) and observation updates need a few main-actor turns before the frame is final.
        for _ in 0..<20 { await Task.yield() }
        try await Task.sleep(for: .milliseconds(250))
        let size = CGSize(width: width, height: height ?? host.fittingSize.height)
        host.frame = CGRect(origin: .zero, size: size)
        window.setContentSize(size)
        host.layoutSubtreeIfNeeded()
        let scale: CGFloat = 2
        let bitmap = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ))
        bitmap.size = size
        NSAppearance(named: appearance)?.performAsCurrentDrawingAppearance {
            host.cacheDisplay(in: host.bounds, to: bitmap)
        }
        try #require(bitmap.representation(using: .png, properties: [:])).write(to: url)
        window.contentView = nil
    }
}

/// The mockup day: Wed Dec 16 2026, 14:25 UTC. Reading (Learning) runs since 14:10 with a note.
@MainActor
private struct SnapshotDay {
    let store: TimeStore
    let model: AppModel

    init(running: Bool) throws {
        let calendar = Calendar(identifier: .gregorian)
        let day = calendar.date(from: DateComponents(timeZone: .gmt, year: 2026, month: 12, day: 16))!
        func at(_ offsetDays: Int, _ hour: Int, _ minute: Int = 0) -> Date {
            day.addingTimeInterval(Double(offsetDays * 86_400 + hour * 3600 + minute * 60))
        }
        store = try TimeStore.inMemory(time: SnapshotClock(instant: at(0, 14, 25)))
        let deep = try store.addCategory(name: "Deep work", colorHex: CategoryTone.slate.hex)
        let learning = try store.addCategory(name: "Learning", colorHex: CategoryTone.meadow.hex)
        let meetings = try store.addCategory(name: "Meetings", colorHex: CategoryTone.lilac.hex)
        let writing = try store.addCategory(name: "Writing", colorHex: CategoryTone.ember.hex)
        // Previous week (Dec 7–13) for the comparison line, then Mon–Wed of this week.
        for offset in [-9, -8, -7, -6, -5] {
            try store.addEntry(span: TimeSpan(start: at(offset, 9), end: at(offset, 12)), category: deep,
                               title: "Time tracker v2", notes: nil)
            try store.addEntry(span: TimeSpan(start: at(offset, 13), end: at(offset, 14)), category: meetings,
                               title: "Team sync", notes: nil)
        }
        for offset in [-2, -1] {
            try store.addEntry(span: TimeSpan(start: at(offset, 9), end: at(offset, 12, 30)), category: deep,
                               title: "Time tracker v2", notes: nil)
            try store.addEntry(span: TimeSpan(start: at(offset, 14), end: at(offset, 15, 30)), category: writing,
                               title: "Spec draft", notes: nil)
        }
        try store.addEntry(span: TimeSpan(start: at(0, 9), end: at(0, 10)), category: learning, title: "Reading",
                           notes: nil)
        try store.addEntry(span: TimeSpan(start: at(0, 10), end: at(0, 12)), category: deep, title: "Time tracker v2",
                           notes: nil)
        try store.addEntry(span: TimeSpan(start: at(0, 13), end: at(0, 14)), category: meetings, title: "Team sync",
                           notes: nil)
        if running {
            try store.startTimer(category: learning, title: "Reading",
                                 notes: "ch. 4, state machines. Try the enum-with-payload idea",
                                 startedAt: at(0, 14, 10))
        }
        model = AppModel(store: store)
    }
}

private struct SnapshotClock: TimeProvider {
    let instant: Date
    func now() -> Date { instant }
}

/// Every action style in its states, as Stats and the popover use them.
private struct SnapshotButtons: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Space.x4) {
            ForEach(ButtonKind.allCases, id: \.self) { kind in
                HStack(spacing: Space.x4) {
                    ButtonShellBody(kind: kind, appearance: .resolve(isEnabled: true, isPressed: false),
                                    label: Text("Normal"))
                    ButtonShellBody(kind: kind, appearance: .resolve(isEnabled: true, isPressed: true),
                                    label: Text("Pressed"))
                    ButtonShellBody(kind: kind, appearance: .resolve(isEnabled: false, isPressed: false),
                                    label: Text("Disabled"))
                }
            }
        }
        .padding(Space.x6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.surfaceCanvas)
    }
}
