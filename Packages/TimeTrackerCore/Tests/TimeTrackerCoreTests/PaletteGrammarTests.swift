import Foundation
import Testing
@testable import TimeTrackerCore

struct PaletteGrammarTests {
    // MARK: Note

    @Test func textAfterTheFirstDoubleSlashIsTheNoteVerbatim() {
        let line = PaletteGrammar.line("Reading -15m // ch. 4, see http://x // y")
        #expect(line.words == ["Reading"])
        #expect(line.shift == PaletteShift(token: "-15m", seconds: 900))
        #expect(line.note == "ch. 4, see http://x // y")
    }

    @Test func emptyNoteAfterDoubleSlashSavesNoNote() {
        #expect(PaletteGrammar.line("Reading //").note == nil)
        #expect(PaletteGrammar.line("Reading //   ").note == nil)
    }

    @Test func doubleSlashWithoutSpacesStillStartsTheNote() {
        let line = PaletteGrammar.line("Reading//fast")
        #expect(line.words == ["Reading"])
        #expect(line.note == "fast")
    }

    // MARK: Shift

    @Test(arguments: [
        ("-15m", 900.0), ("-2h", 7200.0), ("-1h30m", 5400.0), ("-12h", 43_200.0), ("-0h5m", 300.0)
    ])
    func shiftForms(token: String, seconds: Double) {
        #expect(PaletteGrammar.shiftSeconds(token) == seconds)
    }

    @Test(arguments: ["-0m", "-0h", "-5x", "-m", "15m", "-1h60m", "--5m", "-h5m", "-1.5h", "-1m30h"])
    func zeroOrMalformedShiftIsTitleText(token: String) {
        #expect(PaletteGrammar.shiftSeconds(token) == nil)
        let line = PaletteGrammar.line("Reading \(token)")
        #expect(line.shift == nil && line.tooLongShift == nil)
        #expect(line.words == ["Reading", token])
    }

    @Test func shiftOverTwelveHoursIsAnErrorNotTitleText() {
        let line = PaletteGrammar.line("Reading -15h")
        #expect(line.words == ["Reading"])
        #expect(line.shift == nil)
        #expect(line.tooLongShift == "-15h")
        #expect(PaletteGrammar.line("Reading -12h1m").tooLongShift == "-12h1m")
        #expect(PaletteGrammar.line("Reading -721m").tooLongShift == "-721m")
    }

    @Test func shiftMustBeTheLastTokenBeforeTheNote() {
        let line = PaletteGrammar.line("Reading -15m later // n")
        #expect(line.shift == nil)
        #expect(line.words == ["Reading", "-15m", "later"])
    }

    @Test func lineWithOnlyAShiftHasNoWords() {
        let line = PaletteGrammar.line("-15m")
        #expect(line.words.isEmpty)
        #expect(line.shift?.seconds == 900)
    }

    // MARK: Words and hash

    @Test func hashTokensStayPlainTitleText() {
        #expect(PaletteGrammar.line("plan #home #a").words == ["plan", "#home", "#a"])
    }

    @Test func whitespaceIsCollapsedAndUnicodeKept() {
        #expect(PaletteGrammar.line("  Спорт   🏃  бег ").words == ["Спорт", "🏃", "бег"])
    }

    @Test func lineIsClosedAfterTrailingSpaceShiftOrNote() {
        #expect(!PaletteGrammar.line("Writing").isClosed)
        #expect(PaletteGrammar.line("Writing ").isClosed)
        #expect(PaletteGrammar.line("Writing -5m").isClosed)
        #expect(PaletteGrammar.line("Writing//x").isClosed)
        #expect(!PaletteGrammar.line("Writing spec").isClosed)
        #expect(!PaletteGrammar.line("").isClosed)
    }

    // MARK: Completion

    @Test func completionOffersTheRestOfACategoryName() {
        let names = ["Writing", "Deep work"]
        #expect(PaletteGrammar.completion(for: "wri", among: names) == "Writing ")
        #expect(PaletteGrammar.completionSuffix(for: "wri", among: names) == "ting")
        #expect(PaletteGrammar.completion(for: "deep w", among: names) == "Deep work ")
        #expect(PaletteGrammar.completionSuffix(for: "deep w", among: names) == "ork")
    }

    @Test func noCompletionForExactNamesTrailingSpaceOrNoMatch() {
        let names = ["Writing"]
        #expect(PaletteGrammar.completion(for: "Writing", among: names) == nil)
        #expect(PaletteGrammar.completion(for: "wri ", among: names) == nil)
        #expect(PaletteGrammar.completion(for: "xyz", among: names) == nil)
        #expect(PaletteGrammar.completion(for: "   ", among: names) == nil)
        #expect(PaletteGrammar.completionSuffix(for: "", among: names) == nil)
    }
}
