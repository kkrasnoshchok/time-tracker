import AppKit
import Foundation
import SwiftUI
import Testing
import TimeTrackerCore
@testable import TimeTracker

/// Renders the palette rows and category chips to PNG in light and blue-black dark, for the author's
/// visual pass (E03A-REQ-26). Runs only when `TT_SNAPSHOT_DIR` is set, so the default test run writes nothing.
/// TS analogy: a Storybook screenshot job behind an env flag.
@MainActor
struct PaletteSnapshotRender {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["TT_SNAPSHOT_DIR"] != nil))
    func renderPaletteInBothThemes() async throws {
        let directory = URL(fileURLWithPath: try #require(ProcessInfo.processInfo.environment["TT_SNAPSHOT_DIR"]))
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let fixture = try PaletteFixture()
        await fixture.viewModel.refreshRecents()
        for (name, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
            for (state, input) in fixture.states {
                fixture.viewModel.input = input
                let view = PaletteSnapshotView(viewModel: fixture.viewModel, hex: fixture.hex)
                    .environment(\.colorScheme, appearance == .darkAqua ? .dark : .light)
                let url = directory.appendingPathComponent("palette-\(state)-\(name).png")
                try render(view, appearance: appearance, to: url)
            }
        }
    }

    private func render(_ view: some View, appearance: NSAppearance.Name, to url: URL) throws {
        var data: Data?
        NSAppearance(named: appearance)?.performAsCurrentDrawingAppearance {
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            if let image = renderer.nsImage, let tiff = image.tiffRepresentation,
               let bitmap = NSBitmapImageRep(data: tiff) {
                data = bitmap.representation(using: .png, properties: [:])
            }
        }
        try #require(data).write(to: url)
    }
}

/// The mockup day of docs/v2/mockups/palette.html: now 14:25, Team sync 13:00–14:00, Reading in Learning.
@MainActor
private struct PaletteFixture {
    let store: TimeStore
    let viewModel: PaletteViewModel
    let states = [
        ("p1-empty", ""), ("p2-one-line", "Reading -15m // ch. 4, state machines"),
        ("typed-chip", "Writing Spec draft"), ("typed-chip-cleared", "Spec draft"),
        ("p4-unknown-word", "Gardening plan #home"), ("p5-too-long", "Reading -15h"),
        ("p5-overlap", "Reading -40m"), ("p3-completion", "wri")
    ]

    init() throws {
        let calendar = Calendar(identifier: .gregorian)
        let day = calendar.date(from: DateComponents(timeZone: .gmt, year: 2026, month: 12, day: 16))!
        func at(_ hour: Int, _ minute: Int = 0) -> Date { day.addingTimeInterval(Double(hour * 3600 + minute * 60)) }
        store = try TimeStore.inMemory(time: FixedClock(instant: at(14, 25)))
        let deep = try store.addCategory(name: "Deep work", colorHex: CategoryTone.slate.hex)
        let learning = try store.addCategory(name: "Learning", colorHex: CategoryTone.meadow.hex)
        let meetings = try store.addCategory(name: "Meetings", colorHex: CategoryTone.lilac.hex)
        try store.addCategory(name: "Writing", colorHex: CategoryTone.ember.hex)
        try store.addEntry(span: TimeSpan(start: at(9), end: at(10)), category: learning, title: "Reading", notes: nil)
        try store.addEntry(span: TimeSpan(start: at(10), end: at(12)), category: deep, title: "Time tracker v2",
                           notes: nil)
        try store.addEntry(span: TimeSpan(start: at(13), end: at(14)), category: meetings, title: "Team sync",
                           notes: nil)
        viewModel = PaletteViewModel(store: store, timeZone: .gmt) { CategoryTone.nextFree(usedStoredHexes: $0).hex }
    }

    func hex(_ name: String) -> String {
        store.categories().first { $0.name == name }?.colorHex ?? ""
    }
}

private struct FixedClock: TimeProvider {
    let instant: Date
    func now() -> Date { instant }
}

/// The palette without its NSTextField (ImageRenderer cannot draw AppKit controls): the line is drawn as text.
private struct PaletteSnapshotView: View {
    let viewModel: PaletteViewModel
    let hex: (String) -> String

    var body: some View {
        let split = CategoryResolver.split(viewModel.input, among: viewModel.categoryNames)
        let field = split?.rest ?? viewModel.input
        VStack(spacing: 0) {
            HStack(spacing: Space.x3) {
                Image(systemName: "magnifyingglass").typeRole(.paletteInput).foregroundStyle(Color.textTertiary)
                PaletteChipView(typed: split?.name, chip: viewModel.chip, armed: false, hex: hex)
                let line = field.isEmpty
                    ? Text("What are you working on?").foregroundStyle(Color.textTertiary)
                    : Text(field).foregroundStyle(Color.textPrimary)
                Text("\(line)\(Text(viewModel.completionSuffix ?? "").foregroundStyle(Color.textGhost))")
                    .typeRole(.paletteInput)
                Spacer()
            }
            .padding(.horizontal, Space.x4)
            .frame(height: Space.paletteFieldHeight)
            if !viewModel.items.isEmpty {
                PaletteOptionList(items: viewModel.items, selectedIndex: viewModel.selectedIndex, hex: hex)
            }
            PaletteActionRow(viewModel: viewModel) {}
            PaletteFooter()
        }
        .frame(width: 640)
        .background(Color.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: Radius.panel, style: .continuous))
        .padding(Space.x6)
        .background(Color.surfaceCanvas)
    }
}
