import Testing
import TimeTrackerCore
@testable import TimeTracker

struct CategoryToneTests {
    @Test(arguments: [
        ("#0A84FF", CategoryTone.slate),
        ("#30D158", .meadow),
        ("#FF9F0A", .ember),
        ("#FF453A", .clay),
        ("#BF5AF2", .lilac),
        ("#64D2FF", .deepTeal),
        ("#FFD60A", .maize),
        ("#AC8E68", .graphite)
    ])
    func coreDefaultHexMapsToItsSlot(hex: String, tone: CategoryTone) {
        #expect(CategoryTone(storedHex: hex) == tone)
        #expect(CategoryTone(storedHex: hex.lowercased()) == tone)
    }

    // OQ-19: v1 stored its muted tone hexes; each keeps a distinct v2 slot at render time.
    @Test(arguments: [
        ("#B4705A", CategoryTone.ember),
        ("#B8964A", .maize),
        ("#8A9A6A", .meadow),
        ("#5F8A88", .deepTeal),
        ("#6F86A0", .slate),
        ("#8D6F8F", .lilac),
        ("#B88A8A", .clay),
        ("#7A7570", .graphite)
    ])
    func v1ToneHexMapsToADistinctSlot(hex: String, tone: CategoryTone) {
        #expect(CategoryTone(storedHex: hex) == tone)
    }

    @Test func eightDefaultsStayDistinct() {
        let hexes = ["#0A84FF", "#30D158", "#FF9F0A", "#FF453A", "#BF5AF2", "#64D2FF", "#FFD60A", "#AC8E68"]
        #expect(Set(hexes.map { CategoryTone(storedHex: $0) }).count == 8)
    }

    @Test(arguments: CategoryTone.allCases)
    func slotHexMapsToItself(tone: CategoryTone) {
        #expect(CategoryTone(storedHex: tone.hex) == tone)
        #expect(CategoryTone(storedHex: tone.darkHex) == tone)
    }

    @Test(arguments: [
        ("#6A9149", CategoryTone.meadow),
        ("#9072BB", .lilac),
        ("#A57C14", .maize),
        ("#0F9D9B", .deepTeal),
        ("#C76D4A", .ember),
        ("#4F86C4", .slate),
        ("#BB6670", .clay),
        ("#70747F", .graphite)
    ])
    func hexNearASlotGoesToThatSlot(hex: String, tone: CategoryTone) {
        #expect(CategoryTone(storedHex: hex) == tone)
    }

    @Test func unknownHexGoesToNearestSlotInOklab() {
        // Oklab distance from pure red: ember 0.139, clay 0.156, maize 0.213.
        #expect(CategoryTone(storedHex: "#FF0000") == .ember)
    }

    @MainActor
    @Test func everyCoreCategoryColorGetsItsOwnSlot() {
        let tones = PaletteViewModel.categoryColors.map { CategoryTone(storedHex: $0) }
        #expect(Set(tones).count == PaletteViewModel.categoryColors.count)
    }

    @Test func exactTieGoesToEarlierSlotInOrder() {
        #expect(CategoryTone.tieBreakOrder == [.meadow, .lilac, .maize, .deepTeal, .ember, .slate, .clay, .graphite])
        #expect(CategoryTone.nearest(toDistances: [.slate: 1, .meadow: 1, .clay: 2]) == .meadow)
    }

    @Test(arguments: ["", "#FFF", "red", "#GGGGGG", "0A84FF00", "#0A84F"])
    func invalidHexIsGraphite(hex: String) {
        #expect(CategoryTone(storedHex: hex) == .graphite)
    }

    @Test func everySlotHasAnEnglishName() {
        #expect(CategoryTone.allCases.map(\.displayName)
            == ["Meadow", "Lilac", "Maize", "Deep teal", "Ember", "Slate", "Clay", "Graphite"])
    }

    // MARK: First unused slot

    @Test func noCategoriesGivesMeadow() {
        #expect(CategoryTone.nextFree(usedStoredHexes: []) == .meadow)
    }

    @Test func firstGapInOrderWins() {
        let used = [CategoryTone.meadow, .lilac, .deepTeal].map(\.hex)
        #expect(CategoryTone.nextFree(usedStoredHexes: used) == .maize)
    }

    @Test func brightCoreHexCountsAsItsSlot() {
        // #30D158 is the old green, which maps to meadow.
        #expect(CategoryTone.nextFree(usedStoredHexes: ["#30D158"]) == .lilac)
    }

    @Test func graphiteComesLastForOther() {
        let used = CategoryTone.tieBreakOrder.dropLast().map(\.hex)
        #expect(CategoryTone.nextFree(usedStoredHexes: used) == .graphite)
    }

    @Test func allEightUsedCyclesByCount() {
        let used = CategoryTone.tieBreakOrder.map(\.hex)
        #expect(CategoryTone.nextFree(usedStoredHexes: used) == .meadow)
        #expect(CategoryTone.nextFree(usedStoredHexes: used + used.prefix(3)) == .deepTeal)
    }
}
