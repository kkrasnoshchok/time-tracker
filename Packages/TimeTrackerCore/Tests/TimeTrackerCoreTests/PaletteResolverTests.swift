import Foundation
import Testing
@testable import TimeTrackerCore

struct PaletteResolverTests {
    private let categories = ["Deep work", "Learning", "Writing", "Deep"]
    private let activities = [
        PaletteActivityRef(name: "Reading", category: "Learning"),
        PaletteActivityRef(name: "Reading", category: "Deep work"),
        PaletteActivityRef(name: "Spec draft", category: "Writing")
    ]

    private func primary(_ input: String, ghost: String? = "Deep work") -> PaletteDraft? {
        PaletteResolver.primary(
            PaletteGrammar.line(input), categories: categories, activities: activities, ghost: ghost
        )
    }

    private func newCategory(_ input: String) -> PaletteDraft? {
        PaletteResolver.newCategory(PaletteGrammar.line(input), categories: categories, activities: activities)
    }

    @Test func knownActivityTakesItsMostRecentCategory() {
        let draft = primary("reading -15m // ch. 4")
        #expect(draft == PaletteDraft(
            category: "Learning", chip: .activity, title: "Reading",
            shift: PaletteShift(token: "-15m", seconds: 900), note: "ch. 4"
        ))
    }

    @Test func categoryFirstMakesTheChipAndTheRestIsTheTitle() {
        let draft = primary("writing  Spec   draft")
        #expect(draft?.category == "Writing")
        #expect(draft?.chip == .typed)
        #expect(draft?.title == "Spec draft")
    }

    @Test func longestCategoryNameWins() {
        #expect(primary("deep work notes")?.category == "Deep work")
        #expect(primary("deep notes")?.category == "Deep")
    }

    @Test func categoryAloneNeedsAClosingSpaceOrShift() {
        #expect(primary("Writing ") == PaletteDraft(category: "Writing", chip: .typed, title: nil))
        #expect(primary("Writing -5m")?.chip == .typed)
        let typing = primary("Writing")
        #expect(typing?.chip == .ghost)
        #expect(typing?.title == "Writing")
    }

    @Test func unknownTextGoesToTheGhostCategoryWithHashAsText() {
        let draft = primary("Gardening plan #home")
        #expect(draft == PaletteDraft(category: "Deep work", chip: .ghost, title: "Gardening plan #home"))
    }

    @Test func noGhostAndNoMatchGivesNoPrimary() {
        #expect(primary("Gardening", ghost: nil) == nil)
    }

    @Test func emptyWordsGiveNothing() {
        #expect(primary("") == nil)
        #expect(primary("-15m // note") == nil)
        #expect(newCategory("") == nil)
    }

    @Test func unknownFirstWordOffersANewCategoryWithTheRestAsTitle() {
        let draft = newCategory("Gardening plan #home -5m // soil")
        #expect(draft == PaletteDraft(
            category: "Gardening", chip: .new, title: "plan #home",
            shift: PaletteShift(token: "-5m", seconds: 300), note: "soil"
        ))
        #expect(newCategory("Gardening")?.title == nil)
    }

    @Test func noNewCategoryForAKnownCategoryOrActivity() {
        #expect(newCategory("learning stuff") == nil)
        #expect(newCategory("Reading") == nil)
        #expect(newCategory("Spec draft") == nil)
    }
}
