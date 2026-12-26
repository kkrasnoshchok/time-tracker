import Testing
@testable import TimeTracker

struct ToneSwatchTests {
    @Test func currentToneIsSelectedByMapping() {
        // A bright stored hex selects the tone it maps to.
        #expect(ToneSwatch.isSelected(.ember, storedHex: "#FF9F0A"))
        #expect(!ToneSwatch.isSelected(.maize, storedHex: "#FF9F0A"))
    }

    @Test func exactlyOneSwatchSelected() {
        let selected = CategoryTone.allCases.filter { ToneSwatch.isSelected($0, storedHex: "#4F86C3") }
        #expect(selected == [.slate])
    }

    @Test func accessibilityNameHasToneAndState() {
        #expect(ToneSwatch.accessibilityName(.meadow, isSelected: false) == "Meadow")
        #expect(ToneSwatch.accessibilityName(.meadow, isSelected: true) == "Meadow, selected")
    }

    @Test func everyToneHasAName() {
        #expect(Set(CategoryTone.allCases.map { ToneSwatch.displayName($0) }).count == 8)
    }

    @Test func pickerOrderCoversEveryTone() {
        #expect(Set(CategoryTone.tieBreakOrder) == Set(CategoryTone.allCases))
        #expect(CategoryTone.tieBreakOrder.count == CategoryTone.allCases.count)
    }
}
