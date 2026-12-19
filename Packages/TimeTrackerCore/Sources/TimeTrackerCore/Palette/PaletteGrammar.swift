import Foundation

/// A `-15m` / `-2h` / `-1h30m` token at the end of the title: the entry started that long before now.
public struct PaletteShift: Equatable, Sendable {
    public let token: String
    public let seconds: TimeInterval

    public init(token: String, seconds: TimeInterval) {
        self.token = token
        self.seconds = seconds
    }
}

/// One palette line split by the v2 grammar `[category] title [shift] [// note]` (EXPERIENCE.md, Palette grammar).
/// Like a parsed URL in TS: plain data, no store lookups.
public struct PaletteLine: Equatable, Sendable {
    /// Title words before the shift, whitespace collapsed. `#word` stays a word (no tags in v2).
    public var words: [String] = []
    /// The user typed a separator after the last word (space, shift or `//`), so a typed category is complete.
    public var isClosed = false
    public var shift: PaletteShift?
    /// A shift token over `PaletteGrammar.maxShift`; nothing may start while it is set.
    public var tooLongShift: String?
    /// Text after the first `//`, trimmed; `nil` when empty.
    public var note: String?

    public var isBlank: Bool {
        words.isEmpty && shift == nil && tooLongShift == nil && note == nil
    }
}

public enum PaletteGrammar {
    public static let noteMarker = "//"
    /// Longest allowed shift (OQ-24, decided 2026-12-16): longer backfill belongs in the Journal.
    public static let maxShift: TimeInterval = 12 * 3600

    public static func line(_ input: String) -> PaletteLine {
        var line = PaletteLine()
        let body: Substring
        if let marker = input.range(of: noteMarker) {
            body = input[..<marker.lowerBound]
            let note = input[marker.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
            line.note = note.isEmpty ? nil : note
            line.isClosed = true
        } else {
            body = input[...]
        }
        var words = body.split(whereSeparator: \.isWhitespace).map(String.init)
        if let last = words.last, let seconds = shiftSeconds(last) {
            words.removeLast()
            if seconds > maxShift {
                line.tooLongShift = last
            } else {
                line.shift = PaletteShift(token: last, seconds: seconds)
            }
            line.isClosed = true
        }
        if body.last?.isWhitespace == true, !words.isEmpty { line.isClosed = true }
        line.words = words
        return line
    }

    /// Seconds for `-Nm`, `-Nh` or `-NhMm` (M < 60), or `nil` when the token is title text (`-0m`, `-5x`).
    /// The 12 h cap is applied by `line(_:)`, not here.
    public static func shiftSeconds(_ token: String) -> TimeInterval? {
        guard token.hasPrefix("-") else { return nil }
        var rest = token.dropFirst()
        var hours = 0
        if let hourMark = rest.firstIndex(of: "h") {
            guard let value = digits(rest[..<hourMark]) else { return nil }
            hours = value
            rest = rest[rest.index(after: hourMark)...]
        }
        var minutes = 0
        if !rest.isEmpty {
            guard rest.last == "m", let value = digits(rest.dropLast()) else { return nil }
            if token.contains("h"), value >= 60 { return nil }
            minutes = value
        } else if !token.contains("h") {
            return nil
        }
        let (hourSeconds, overflow) = hours.multipliedReportingOverflow(by: 3600)
        guard !overflow else { return nil }
        let total = TimeInterval(hourSeconds) + TimeInterval(minutes) * 60
        return total > 0 ? total : nil
    }

    /// The input after ⇥: the completed category name and a space, or `nil` when nothing completes.
    public static func completion(for input: String, among categories: [String]) -> String? {
        let typed = String(input.drop(while: \.isWhitespace))
        guard !typed.isEmpty, typed.last?.isWhitespace == false else { return nil }
        let key = NameKey.normalize(typed)
        for name in categories {
            let nameKey = NameKey.normalize(name)
            if nameKey.hasPrefix(key), nameKey != key { return name + " " }
        }
        return nil
    }

    /// The ghost text drawn after the caret (in ink-4) that ⇥ accepts.
    public static func completionSuffix(for input: String, among categories: [String]) -> String? {
        guard let completed = completion(for: input, among: categories) else { return nil }
        let name = completed.dropLast()
        let typedCount = input.drop(while: \.isWhitespace).count
        guard name.count > typedCount else { return nil }
        return String(name.dropFirst(typedCount))
    }

    private static func digits(_ text: Substring) -> Int? {
        guard !text.isEmpty, text.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        return Int(text)
    }
}
