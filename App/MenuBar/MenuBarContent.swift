import SwiftUI
import TimeTrackerCore

/// The popover (DESIGN.md popover, mockups M1–M4). Running: live card, note, footer. Idle: start row,
/// the last 3 activities to resume, footer. Shortcuts live in Settings, not here (feedback 2026-12-20).
struct MenuBarContent: View {
    let model: AppModel
    let onTogglePalette: () -> Void
    @State private var fitter = PopoverWindowFitter()
    let request: PopoverRequest
    @AppStorage(ReportTimeZone.key) private var zoneIdentifier = ""
    @State private var recents: [ActivitySnapshot] = []
    @State private var today: TimeInterval = 0

    private var calendar: ReportCalendar { ReportTimeZone.calendar(for: zoneIdentifier) }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.x2) {
            if let entry = model.running {
                // `.id` is like React's `key`: a new entry remounts the view, so `notes` state resets.
                RunningTimerView(model: model, entry: entry, noteRequest: request.note,
                                 timeZone: calendar.timeZone, onSwitch: onTogglePalette)
                    .id(entry.persistentModelID)
            } else {
                idle
            }
            if let message = model.errorMessage {
                ErrorStrip(message)
            }
            footer
        }
        .padding(Space.x2)
        .frame(width: 340)
        .fixedSize(horizontal: false, vertical: true)
        .background(Color.surfaceCard)
        // The `MenuBarExtra` window never shrinks by itself, so we resize it to the content.
        .background(PopoverWindowProbe(fitter: fitter))
        .onGeometryChange(for: CGSize.self) { $0.size } action: { fitter.fit(toContent: $0) }
        .task(id: model.running?.id) {
            guard model.running == nil else { return }
            let store = model.store
            recents = (try? await store.reader.recents(limit: 3, revision: store.revision))?.values ?? []
        }
        .task(id: TodayKey(revision: model.store.revision, minute: Int(model.now.timeIntervalSince1970 / 60))) {
            await loadToday()
        }
    }

    private struct TodayKey: Hashable {
        let revision: UInt64
        let minute: Int
    }

    private func loadToday() async {
        let store = model.store
        let now = model.now
        guard let day = calendar.range(for: .day, containing: now),
              let read = try? await store.reader.period(from: day.lowerBound, to: day.upperBound, now: now,
                                                        revision: store.revision) else { return }
        today = DayProjection.project(read.values, in: day, calendar: calendar, now: now).first?.total ?? 0
    }

    private var idle: some View {
        VStack(alignment: .leading, spacing: Space.x1) {
            if request.note != nil {
                Text(PopoverText.idleNoteHint)
                    .typeRole(.caption)
                    .foregroundStyle(Color.textSecondary)
                    .padding(Space.x3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.surfaceInset, in: RoundedRectangle(cornerRadius: Radius.row))
            }
            Button(action: onTogglePalette) {
                HStack {
                    Text(PopoverText.startTimer)
                    Spacer()
                    if let keys = HotkeyService.shortcutDescription(for: .togglePalette) { KeyHint(keys: keys) }
                }
                .typeRole(.bodyEmphasis)
                .foregroundStyle(Color.accentText)
                .padding(.horizontal, Space.x3)
                .frame(maxWidth: .infinity, minHeight: Space.rowHeight)
                .background(Color.accentSoft, in: RoundedRectangle(cornerRadius: Radius.row))
                .contentShape(Rectangle())
            }
            .buttonStyle(.row)
            .accessibilityLabel(PopoverText.idleHint(
                paletteShortcut: HotkeyService.shortcutDescription(for: .togglePalette)))
            if !recents.isEmpty {
                Text("Resume")
                    .typeRole(.micro)
                    .textCase(.uppercase)
                    .foregroundStyle(Color.textTertiary)
                    .padding(.horizontal, Space.x3)
                    .padding(.top, Space.x2)
                ForEach(recents) { activity in
                    Button { model.resume(activity) } label: {
                        HStack(spacing: Space.x3) {
                            if let category = activity.category {
                                CategoryToken(name: category.name, storedHex: category.colorHex)
                            }
                            Text(activity.name)
                                .typeRole(.bodyEmphasis)
                                .foregroundStyle(Color.textPrimary)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, Space.x3)
                        .frame(maxWidth: .infinity, minHeight: Space.rowHeight)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.row)
                    .accessibilityLabel("Resume \(activity.name)")
                }
            }
        }
    }

    /// "Today 4h 20m" and Journal ⌘J (DESIGN.md popover footer).
    private var footer: some View {
        HStack(spacing: Space.x2) {
            Text("Today").foregroundStyle(Color.textTertiary)
            Text(PopoverText.today(today)).foregroundStyle(Color.textPrimary).fontWeight(.medium).tabularFigures()
            Spacer()
            Button { AppRouter.shared.openJournal() } label: {
                HStack(spacing: Space.x2) { Text("Journal"); KeyHint(keys: "⌘J") }
            }
            .buttonStyle(.text)
            .keyboardShortcut("j", modifiers: .command)
        }
        .typeRole(.caption)
        .padding(.horizontal, Space.x2)
        .padding(.top, Space.x1)
    }
}
