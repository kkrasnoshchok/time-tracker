import SwiftUI
import TimeTrackerCore

/// The v2 palette (E03a S2/S3): one line `[category] title [-15m] [// note]`, Return starts and closes at once.
/// The view only renders `PaletteViewModel` state and forwards keys; the grammar lives in Core.
struct PaletteView: View {
    @Bindable var viewModel: PaletteViewModel
    let model: AppModel
    let presentation: PalettePresentation
    let onClose: () -> Void
    @FocusState private var focused: Bool
    /// Caret/selection inside the text field, like a ref to the input's `selectionStart`.
    @State private var textSelection: TextSelection?
    /// First ⌫ at the field start arms the typed chip; the second turns it back into text (E03A-REQ-12).
    @State private var chipArmed = false

    private static let placeholder: LocalizedStringKey = "What are you working on?"

    var body: some View {
        VStack(spacing: 0) {
            inputRow
            if let entry = model.running {
                PaletteRunningRow(entry: entry, elapsed: model.elapsed)
            }
            if !viewModel.items.isEmpty {
                PaletteOptionList(
                    items: viewModel.items, selectedIndex: viewModel.selectedIndex, hex: hex(forCategory:)
                )
            }
            PaletteActionRow(viewModel: viewModel) { handle(viewModel.enterAtEarliest()) }
            PaletteFooter()
        }
        .frame(width: 640)
        // Unstyled text takes ink, which follows the light or blue-black theme (E03A-REQ-26).
        .foregroundStyle(Color.textPrimary)
        .background(Color.surfaceCard, in: panelShape)
        .clipShape(panelShape)
        .hairlineRing(panelShape, variant: .palette)
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { note in
            guard note.object is PalettePanel else { return }
            focused = true
            // The field takes focus on this run loop turn; the interval closes on the next one (AD-19).
            Task { @MainActor in
                PerfSignposts.endPaletteOpen()
                await viewModel.refreshRecents()
            }
        }
        .onChange(of: presentation.isVisible, initial: true) { _, isVisible in
            focused = isVisible
            chipArmed = false
        }
        .task(id: focused) {
            if focused { await viewModel.refreshRecents() }
        }
        .onChange(of: focused) {
            if focused && presentation.isVisible { PerfSignposts.endPaletteOpen() }
        }
    }

    private var panelShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
    }

    // MARK: Input

    /// Category the user typed first, if any. Recomputed on each render from the live store.
    private var typedSplit: CategoryResolver.Split? {
        CategoryResolver.split(viewModel.input, among: categoryNames)
    }

    private var inputRow: some View {
        let split = typedSplit
        return HStack(spacing: Space.x3) {
            Image(systemName: "magnifyingglass")
                .typeRole(.paletteInput)
                .foregroundStyle(Color.textTertiary)
                .accessibilityHidden(true)
            PaletteChipView(typed: split?.name, chip: viewModel.chip, armed: chipArmed, hex: hex(forCategory:))
            inputField(split: split)
        }
        .padding(.horizontal, Space.x4)
        .frame(height: Space.paletteFieldHeight)
    }

    /// The field edits only the text after a typed token; `viewModel.input` stays `prefix + rest`.
    /// Like a controlled `<input value={rest} onChange={e => setInput(prefix + e.target.value)}>`.
    private func inputField(split: CategoryResolver.Split?) -> some View {
        let text = fieldText(split: split)
        let shown = text.wrappedValue.replacingOccurrences(of: CategoryResolver.anchor, with: "")
        return ZStack(alignment: .leading) {
            Text("\(Text(shown).foregroundStyle(Color.textPrimary))\(completion)")
                .typeRole(.paletteInput)
                .lineLimit(1)
                .accessibilityHidden(true)
                .allowsHitTesting(false)
            TextField(
                "",
                text: text,
                selection: $textSelection,
                prompt: Text(Self.placeholder).foregroundStyle(Color.textTertiary)
            )
                .textFieldStyle(.plain)
                .typeRole(.paletteInput)
                // The drawn layer omits the token anchor and adds the completion while the field keeps the caret.
                .foregroundStyle(Color.clear)
                .accessibilityLabel(Self.placeholder)
                .focused($focused)
                .onSubmit { handle(viewModel.enter()) }
                // ⌫ at the field start acts on the chip even when the field has nothing left to delete.
                .onKeyPress(.delete) { backspaceOnChip(split: split) }
                .modifier(PaletteKeys(viewModel: viewModel, onEarliest: { handle(viewModel.enterAtEarliest()) },
                                      onClose: onClose))
        }
    }

    private func fieldText(split: CategoryResolver.Split?) -> Binding<String> {
        Binding(
            get: { split.map(CategoryResolver.fieldText(for:)) ?? viewModel.input },
            set: { newText in
                guard let split else {
                    chipArmed = false
                    viewModel.input = newText
                    return
                }
                let input = CategoryResolver.input(afterEditing: newText, split: split)
                guard input == split.inputAfterBackspace else {
                    chipArmed = false
                    viewModel.input = input
                    return
                }
                switch CategoryResolver.backspace(armed: chipArmed) {
                case .arm:
                    chipArmed = true
                case .dissolve:
                    chipArmed = false
                    viewModel.input = input
                    if let offset = CategoryResolver.caretOffsetAfterDissolve(split, among: categoryNames) {
                        textSelection = TextSelection(insertionPoint: input.index(input.startIndex, offsetBy: offset))
                    }
                }
            }
        )
    }

    private func backspaceOnChip(split: CategoryResolver.Split?) -> KeyPress.Result {
        guard let split, CategoryResolver.backspaceReachesChip(rest: split.rest, caretOffset: caretOffset) else {
            return .ignored
        }
        switch CategoryResolver.backspace(armed: chipArmed) {
        case .arm:
            chipArmed = true
        case .dissolve:
            chipArmed = false
            let input = split.inputAfterBackspace
            viewModel.input = input
            if let offset = CategoryResolver.caretOffsetAfterDissolve(split, among: categoryNames) {
                textSelection = TextSelection(insertionPoint: input.index(input.startIndex, offsetBy: offset))
            }
        }
        return .handled
    }

    /// Caret position in the field text when the selection is a plain insertion point.
    private var caretOffset: Int? {
        guard let textSelection, case .selection(let range) = textSelection.indices, range.isEmpty else { return nil }
        let text = fieldText(split: typedSplit).wrappedValue
        guard range.lowerBound <= text.endIndex else { return nil }
        return text.distance(from: text.startIndex, to: range.lowerBound)
    }

    /// Ghost completion after the caret that ⇥ accepts (E03A-REQ-11).
    private var completion: Text {
        Text(viewModel.completionSuffix ?? "").foregroundStyle(Color.textGhost)
    }

    // MARK: Helpers

    private var categoryNames: [String] {
        viewModel.categoryNames
    }

    private func hex(forCategory name: String) -> String {
        viewModel.categoryHexes[name] ?? ""
    }

    private func handle(_ outcome: PaletteOutcome) {
        model.refresh()
        if outcome == .started {
            chipArmed = false
            onClose()
        }
    }
}
