import Foundation
import SQLite3

/// Raw SQLite reads for disk tests: what is in a file, independent of SwiftData.
final class SQLiteProbe {
    private var handle: OpaquePointer?

    init(path: URL) throws {
        guard sqlite3_open_v2(path.path, &handle, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK else {
            sqlite3_close(handle)
            throw CocoaError(.fileReadCorruptFile)
        }
    }

    deinit {
        sqlite3_close(handle)
    }

    /// Every row of a single-column query, as text (`nil` for SQL NULL).
    func strings(_ sql: String) throws -> [String?] {
        try rows(sql) { statement in
            sqlite3_column_text(statement, 0).map { String(cString: $0) }
        }
    }

    /// Core Data stores a `UUID` attribute as a 16-byte blob.
    func uuids(_ sql: String) throws -> [UUID] {
        try rows(sql) { Self.uuid($0, 0) }.compactMap { $0 }
    }

    /// Rows of two columns: a UUID blob and its text or second UUID rendered as text (`?` when unreadable).
    func uuidRows(_ sql: String) throws -> [(UUID?, String)] {
        try rows(sql) { statement in
            let second = Self.uuid(statement, 1)?.uuidString
                ?? sqlite3_column_text(statement, 1).map { String(cString: $0) } ?? "?"
            return (Self.uuid(statement, 0), second)
        }
    }

    private static func uuid(_ statement: OpaquePointer, _ column: Int32) -> UUID? {
        guard sqlite3_column_bytes(statement, column) == 16, let bytes = sqlite3_column_blob(statement, column) else {
            return nil
        }
        return NSUUID(uuidBytes: bytes.assumingMemoryBound(to: UInt8.self)) as UUID
    }

    func int(_ sql: String) throws -> Int {
        try rows(sql) { Int(sqlite3_column_int64($0, 0)) }.first ?? 0
    }

    func execute(_ sql: String) throws {
        guard sqlite3_exec(handle, sql, nil, nil, nil) == SQLITE_OK else { throw CocoaError(.fileWriteUnknown) }
    }

    private func rows<T>(_ sql: String, _ read: (OpaquePointer) -> T) throws -> [T] {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(handle, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            throw CocoaError(.fileReadUnknown)
        }
        defer { sqlite3_finalize(statement) }
        var result: [T] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            result.append(read(statement))
        }
        return result
    }
}
