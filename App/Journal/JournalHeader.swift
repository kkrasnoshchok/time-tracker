import SwiftUI
import TimeTrackerCore

/// "Week 51 · Dec 14 – 20", the selected day as the headline, and the day strip (J1).
struct JournalHeader: View {
    let journal: JournalViewModel
    let isToday: Bool
    let onSelect: (Date) -> Void
    let onToday: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.x2) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: Space.x2) {
                    if let strip = journal.strip {
                        Text(strip.title.uppercased())
                            .typeRole(.micro)
                            .foregroundStyle(Color.textSecondary)
                    }
                    if let title = journal.selectedDayTitle {
                        Text(title)
                            .typeRole(.title)
                            .foregroundStyle(Color.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
                Spacer()
                if !isToday {
                    Button(action: onToday) {
                        HStack(spacing: Space.x2) {
                            Text("Today")
                            KeyHint(keys: "T")
                        }
                    }
                    .buttonStyle(.secondary)
                }
            }
            if let strip = journal.strip {
                DayStripView(strip: strip, onSelect: onSelect)
            }
        }
    }
}

/// J3: an empty day teaches the next key; a search or category filter without results says so.
struct JournalEmptyState: View {
    let journal: JournalViewModel

    var body: some View {
        VStack(spacing: Space.x2) {
            let query = journal.filter.text.trimmingCharacters(in: .whitespacesAndNewlines)
            if !query.isEmpty {
                let scope = journal.selectedDay == nil ? "" : " this week"
                Text("No entries match “\(query)”\(scope).")
                    .typeRole(.body)
                    .foregroundStyle(Color.textSecondary)
                Button("Clear search") { journal.setSearch("") }
                    .keyboardShortcut(.delete, modifiers: .command)
            } else if journal.filter.hidesGaps {
                Text("No entries match.")
                    .typeRole(.body)
                    .foregroundStyle(Color.textSecondary)
            } else if let title = journal.emptyDayTitle {
                Text(title).typeRole(.title).foregroundStyle(Color.textPrimary)
                Text("Log time you forgot with N, or start a timer with ⌃⌥T.")
                    .typeRole(.body)
                    .foregroundStyle(Color.textSecondary)
            } else {
                Text("No entries yet.").typeRole(.body).foregroundStyle(Color.textSecondary)
            }
        }
    }
}
