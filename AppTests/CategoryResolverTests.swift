import SwiftUI
import Testing
@testable import TimeTracker

struct CategoryResolverTests {
    private let names = ["Работа", "Учёба", "Deep Work", "Deep"]

    @Test func matchingNameFollowedBySpaceSplitsPrefixAndRest() {
        let split = CategoryResolver.split("Работа отчёт #ops -20m", among: names)

        #expect(split?.name == "Работа")
        #expect(split?.prefix == "Работа ")
        #expect(split?.rest == "отчёт #ops -20m")
    }

    @Test func noMatchGivesNoToken() {
        #expect(CategoryResolver.split("Отдых кино", among: names) == nil)
    }

    @Test func nameWithoutFollowingSpaceIsStillPlainText() {
        #expect(CategoryResolver.split("Работа", among: names) == nil)
        #expect(CategoryResolver.split("Работать", among: names) == nil)
    }

    @Test func caseDifferenceStillMatchesAndKeepsTypedPrefix() {
        let split = CategoryResolver.split("рАБОТА x", among: names)

        #expect(split?.name == "Работа")
        #expect(split?.prefix == "рАБОТА ")
        #expect(split?.rest == "x")
    }

    @Test func emptyAndBlankLinesGiveNoToken() {
        #expect(CategoryResolver.split("", among: names) == nil)
        #expect(CategoryResolver.split("   ", among: names) == nil)
    }

    @Test func unicodeNamesMatch() {
        #expect(CategoryResolver.split("учёба  лекция", among: names)?.name == "Учёба")
        #expect(CategoryResolver.split("🏃 бег", among: ["🏃"])?.name == "🏃")
    }

    @Test func longestNameWins() {
        let split = CategoryResolver.split("Deep Work план", among: names)

        #expect(split?.name == "Deep Work")
        #expect(split?.rest == "план")
    }

    @Test func prefixPlusRestIsAlwaysTheOriginalInput() {
        for input in ["Работа  два пробела", "  Работа x", "Работа "] {
            let split = CategoryResolver.split(input, among: names)
            #expect((split?.prefix ?? "") + (split?.rest ?? input) == input)
        }
    }

    @Test func backspaceAtTheStartOfTheRestDeletesTheSeparatorSoTheTokenDissolves() {
        let split = CategoryResolver.split("Работа отчёт", among: names)

        #expect(split?.inputAfterBackspace == "Работаотчёт")
        #expect(CategoryResolver.split("Работаотчёт", among: names) == nil)
    }

    @Test func backspaceWithAnEmptyRestLeavesTheNameAsPlainText() {
        let split = CategoryResolver.split("Работа ", among: names)

        #expect(split?.inputAfterBackspace == "Работа")
    }
}

struct TokenEditingTests {
    private let names = ["Работа"]

    private func split(_ input: String) -> CategoryResolver.Split {
        CategoryResolver.split(input, among: names)!
    }

    @Test func fieldTextStartsWithTheAnchorSoBackspaceHasSomethingToDelete() {
        let text = CategoryResolver.fieldText(for: split("Работа отчёт"))

        #expect(text == CategoryResolver.anchor + "отчёт")
    }

    @Test func typingKeepsThePrefix() {
        let resolved = split("Работа отчёт")
        let edited = CategoryResolver.input(afterEditing: CategoryResolver.anchor + "отчёты", split: resolved)

        #expect(edited == "Работа отчёты")
    }

    @Test func deletingTheAnchorDissolvesTheToken() {
        let resolved = split("Работа отчёт")

        #expect(CategoryResolver.input(afterEditing: "отчёт", split: resolved) == "Работаотчёт")
    }

    @Test func deletingTheAnchorWithAnEmptyRestDissolvesTheToken() {
        let resolved = split("Работа ")

        #expect(CategoryResolver.input(afterEditing: "", split: resolved) == "Работа")
    }

    // Feedback 2026-12-20: the chip stayed after the whole line was replaced or cleared.
    @Test func replacingEverythingDropsTheToken() {
        let resolved = split("Работа отчёт")

        #expect(CategoryResolver.input(afterEditing: "план", split: resolved) == "план")
    }

    @Test func clearingTheWholeFieldDropsTheToken() {
        let resolved = split("Работа отчёт")

        #expect(CategoryResolver.input(afterEditing: "", split: resolved) == "")
    }

    @Test(arguments: [
        // (rest, caret offset in the field text, Backspace reaches the chip)
        ("", nil as Int?, true),
        ("", 1, true),
        ("отчёт", 0, true),
        ("отчёт", 1, true),
        ("отчёт", 2, false),
        ("отчёт", nil, false)
    ])
    func backspaceReachesTheChipOnlyAtTheFieldStart(rest: String, caret: Int?, expected: Bool) {
        #expect(CategoryResolver.backspaceReachesChip(rest: rest, caretOffset: caret) == expected)
    }

    @Test func pastedAnchorsAreStripped() {
        let resolved = split("Работа ")
        let pasted = CategoryResolver.anchor + "a" + CategoryResolver.anchor + "b"

        #expect(CategoryResolver.input(afterEditing: pasted, split: resolved) == "Работа ab")
    }

    @Test func caretAfterDissolveSitsBetweenTheTypedNameAndTheText() {
        #expect(CategoryResolver.caretOffsetAfterDissolve(split("Работа отчёт"), among: names) == 6)
        #expect(CategoryResolver.caretOffsetAfterDissolve(split("рАБОТА x"), among: names) == 6)
        #expect(CategoryResolver.caretOffsetAfterDissolve(split("Работа "), among: names) == 6)
    }

    @Test func caretFollowsTheTypedPrefixNotTheStoredName() {
        // Case-insensitive match whose typed form is shorter than the stored name.
        let resolved = CategoryResolver.Split(name: "STRASSE", prefix: "straße ", rest: "x")

        #expect(CategoryResolver.caretOffsetAfterDissolve(resolved, among: ["STRASSE"]) == 6)
    }

    @Test func noCaretIsSetWhileTheLineStillResolvesToAToken() {
        // Two spaces: Backspace removes one, "Работа два" is still a token.
        #expect(CategoryResolver.caretOffsetAfterDissolve(split("Работа  два"), among: names) == nil)
    }

    @Test func firstBackspaceArmsTheChipAndTheSecondDissolvesIt() {
        #expect(CategoryResolver.backspace(armed: false) == .arm)
        #expect(CategoryResolver.backspace(armed: true) == .dissolve)
    }
}
