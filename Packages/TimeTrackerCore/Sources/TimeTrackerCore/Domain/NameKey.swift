import Foundation

enum NameKey {
    static func compact(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    static func normalize(_ text: String) -> String {
        compact(text).folding(options: .caseInsensitive, locale: Locale(identifier: "en_US_POSIX"))
    }
}
