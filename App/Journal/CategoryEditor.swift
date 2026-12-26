import SwiftUI
import TimeTrackerCore

struct CategoryEditor: View {
    let category: EntryCategory?
    let journal: JournalViewModel
    let onSaved: (EntryCategory) -> Void
    let onDeleted: () -> Void
    let onCancel: () -> Void
    @State private var name: String
    @State private var colorHex: String
    @State private var symbolName: String
    @State private var problem: StoreError?

    private static let symbols = [
        ("circle.fill", "Circle"), ("briefcase", "Briefcase"), ("book", "Book"), ("pencil", "Pencil"),
        ("laptopcomputer", "Computer"), ("person.2", "People"), ("phone", "Phone"), ("envelope", "Mail"),
        ("house", "Home"), ("cup.and.saucer", "Coffee"), ("heart", "Heart"), ("figure.walk", "Walking"),
        ("cart", "Shopping"), ("clock", "Clock"), ("music.note", "Music"), ("star", "Star")
    ]

    init(
        category: EntryCategory?, initialColor: String, journal: JournalViewModel,
        onSaved: @escaping (EntryCategory) -> Void, onDeleted: @escaping () -> Void, onCancel: @escaping () -> Void
    ) {
        self.category = category
        self.journal = journal
        self.onSaved = onSaved
        self.onDeleted = onDeleted
        self.onCancel = onCancel
        _name = State(initialValue: category?.name ?? "")
        _colorHex = State(initialValue: initialColor)
        _symbolName = State(initialValue: category?.symbolName ?? "circle.fill")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.x4) {
                Text(category == nil ? "New category" : "Edit category")
                    .typeRole(.title)
                    .accessibilityAddTraits(.isHeader)
                previews
                VStack(alignment: .leading, spacing: Space.x2) {
                    Text("Name").typeRole(.caption).foregroundStyle(Color.textSecondary)
                    InputField("Name", text: $name).onSubmit(save)
                }
                VStack(alignment: .leading, spacing: Space.x2) {
                    Text("Color").typeRole(.caption).foregroundStyle(Color.textSecondary)
                    ToneSwatchPicker(storedHex: colorHex) { tone in
                        if tone != CategoryTone(storedHex: colorHex) { colorHex = tone.hex }
                    }
                }
                VStack(alignment: .leading, spacing: Space.x2) {
                    Text("Menu bar icon").typeRole(.caption).foregroundStyle(Color.textSecondary)
                    icons
                }
                actions
                if let problem { ErrorStrip(EntryProblem.message(problem)) }
                if let category, !category.isArchived, journal.removal(for: category) == .archive {
                    Text("Archiving keeps this category in Entries and Stats.")
                        .typeRole(.caption)
                        .foregroundStyle(Color.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(1)
        }
        .card()
        .onExitCommand(perform: onCancel)
    }

    private var previews: some View {
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let label = title.isEmpty ? "Category name" : title
        let tone = CategoryTone(storedHex: colorHex)
        return HStack(alignment: .top, spacing: Space.x3) {
            VStack(alignment: .leading, spacing: Space.x2) {
                Text("Token")
                CategoryToken(name: label, storedHex: colorHex)
            }
            VStack(alignment: .leading, spacing: Space.x2) {
                Text("Menu bar preview")
                HStack(spacing: Space.x1) {
                    Image(systemName: symbolName).foregroundStyle(ColorToken.category(tone).color)
                    Text(MenuBarLabel.text(category: label, elapsed: 0))
                        .lineLimit(1)
                        .foregroundStyle(Color.textPrimary)
                }
                .padding(.horizontal, Space.x2)
                .frame(minHeight: 26)
                .background(Color.surfaceCard, in: RoundedRectangle(cornerRadius: Radius.input))
            }
        }
        .typeRole(.caption)
        .foregroundStyle(Color.textSecondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.x3)
        .background(Color.surfaceInset, in: RoundedRectangle(cornerRadius: Radius.row))
    }

    private var icons: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Space.x1), count: 8), spacing: Space.x1) {
            ForEach(Self.symbols, id: \.0) { symbol, label in
                let selected = symbolName == symbol
                Button { symbolName = symbol } label: {
                    Image(systemName: symbol)
                        .typeRole(.body)
                        .frame(maxWidth: .infinity, minHeight: Space.controlHeight)
                        .foregroundStyle(selected ? Color.accentText : Color.textPrimary)
                        .background(selected ? Color.accentSoft : Color.surfaceInset,
                                    in: RoundedRectangle(cornerRadius: Radius.button))
                }
                .buttonStyle(.row)
                .help(label)
                .accessibilityLabel(label)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    private var actions: some View {
        HStack(spacing: Space.x2) {
            if let category { removalAction(category) }
            Spacer(minLength: 0)
            Button("Cancel", action: onCancel).buttonStyle(.text)
            Button(action: save) {
                HStack(spacing: Space.x2) {
                    Text("Save")
                    KeyHint(keys: "⌘↩")
                }
            }
            .buttonStyle(.primary)
            .keyboardShortcut(.return, modifiers: .command)
            .disabled(!canSave)
        }
    }

    @ViewBuilder private func removalAction(_ category: EntryCategory) -> some View {
        if category.isArchived {
            Button("Unarchive") { setArchived(false, for: category) }.buttonStyle(.secondary)
        } else if journal.removal(for: category) == .archive {
            Button("Archive") { setArchived(true, for: category) }
                .buttonStyle(.secondary)
                .help("Keeps existing entries and hides this category from new entries.")
        } else {
            Button("Delete", role: .destructive) { delete(category) }.buttonStyle(.secondary)
        }
    }

    private var canSave: Bool {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        guard let category else { return true }
        return name != category.name || colorHex != category.colorHex || symbolName != category.symbolName
    }

    private func save() {
        guard canSave else { return }
        do {
            if let category {
                try journal.updateCategory(category, name: name, colorHex: colorHex, symbolName: symbolName)
                name = category.name
                onSaved(category)
            } else {
                onSaved(try journal.addCategory(name: name, colorHex: colorHex, symbolName: symbolName))
            }
            problem = nil
        } catch {
            problem = error
        }
    }

    private func setArchived(_ archived: Bool, for category: EntryCategory) {
        do {
            try journal.setArchived(archived, for: category)
            problem = nil
        } catch {
            problem = error
        }
    }

    private func delete(_ category: EntryCategory) {
        do {
            try journal.deleteUnusedCategory(category)
            onDeleted()
        } catch {
            problem = error
        }
    }
}
