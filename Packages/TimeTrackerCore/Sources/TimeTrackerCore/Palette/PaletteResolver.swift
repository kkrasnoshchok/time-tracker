import Foundation

/// A known activity: its canonical name and the name of its category.
public struct PaletteActivityRef: Equatable, Sendable {
    public let name: String
    public let category: String

    public init(name: String, category: String) {
        self.name = name
        self.category = category
    }
}

/// What Return would start: category, title, shift and note, and where the category came from.
public struct PaletteDraft: Equatable, Sendable {
    public enum Chip: Equatable, Sendable {
        /// Default category shown dashed: the category of the most recent entry.
        case ghost
        /// The user typed the category name first.
        case typed
        /// The title matched a known activity, which brings its category.
        case activity
        /// A category that does not exist yet.
        case new
    }

    public var category: String
    public var chip: Chip
    public var title: String?
    public var shift: PaletteShift?
    public var note: String?

    public init(category: String, chip: Chip, title: String?, shift: PaletteShift? = nil, note: String? = nil) {
        self.category = category
        self.chip = chip
        self.title = title
        self.shift = shift
        self.note = note
    }
}

/// Resolves a parsed line against the store's names (EXPERIENCE.md, Palette grammar; OQ-23 decided 2026-12-16).
public enum PaletteResolver {
    /// The Return option: typed category first, then a known activity, then the ghost category.
    public static func primary(
        _ line: PaletteLine, categories: [String], activities: [PaletteActivityRef], ghost: String?
    ) -> PaletteDraft? {
        guard !line.words.isEmpty else { return nil }
        if let typed = typedCategory(line, among: categories) {
            let title = line.words.dropFirst(typed.wordCount).joined(separator: " ")
            return draft(line, category: typed.name, chip: .typed, title: title.isEmpty ? nil : title)
        }
        let title = line.words.joined(separator: " ")
        if let activity = knownActivity(title, among: activities) {
            return draft(line, category: activity.category, chip: .activity, title: activity.name)
        }
        guard let ghost else { return nil }
        return draft(line, category: ghost, chip: .ghost, title: title)
    }

    /// The second option: the first word as a new category when it names no category or activity.
    public static func newCategory(
        _ line: PaletteLine, categories: [String], activities: [PaletteActivityRef]
    ) -> PaletteDraft? {
        guard let first = line.words.first, typedCategory(line, among: categories) == nil else { return nil }
        let firstKey = NameKey.normalize(first)
        guard !categories.contains(where: { NameKey.normalize($0) == firstKey }),
              knownActivity(line.words.joined(separator: " "), among: activities) == nil else { return nil }
        let title = line.words.dropFirst().joined(separator: " ")
        return draft(line, category: first, chip: .new, title: title.isEmpty ? nil : title)
    }

    /// The longest category whose words start the line and are followed by more text or a separator.
    static func typedCategory(_ line: PaletteLine, among categories: [String]) -> (name: String, wordCount: Int)? {
        var best: (name: String, wordCount: Int)?
        let typed = line.words.map(NameKey.normalize)
        for name in categories {
            let nameWords = name.split(whereSeparator: \.isWhitespace).map { NameKey.normalize(String($0)) }
            guard !nameWords.isEmpty, typed.count >= nameWords.count,
                  typed.count > nameWords.count || line.isClosed,
                  Array(typed.prefix(nameWords.count)) == nameWords,
                  nameWords.count > (best?.wordCount ?? 0) else { continue }
            best = (name, nameWords.count)
        }
        return best
    }

    static func knownActivity(_ title: String, among activities: [PaletteActivityRef]) -> PaletteActivityRef? {
        let key = NameKey.normalize(title)
        return activities.first { NameKey.normalize($0.name) == key }
    }

    private static func draft(
        _ line: PaletteLine, category: String, chip: PaletteDraft.Chip, title: String?
    ) -> PaletteDraft {
        PaletteDraft(category: category, chip: chip, title: title, shift: line.shift, note: line.note)
    }
}
