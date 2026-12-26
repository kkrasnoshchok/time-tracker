import Foundation
import SQLite3

public enum SnapshotError: Error, Equatable {
    case targetExists
    case openFailed(String)
    case copyFailed(String)
}

/// Consistent single-file copies of a SQLite store, WAL content included, never by a file copy (AD-6, spike 1.2).
/// The source is opened read-only, so closing it never checkpoints or deletes the source WAL.
/// Call only while no `ModelContainer` holds the source open.
public enum SQLiteSnapshot {
    /// SQLite online backup API (`sqlite3_backup_*`): copies every page a reader of the source sees.
    public static func backup(from source: URL, to target: URL) throws(SnapshotError) {
        try requireFreeTarget(target)
        do {
            try copyPages(from: source, to: target)
        } catch {
            removePartial(target)
            throw error
        }
    }

    private static func copyPages(from source: URL, to target: URL) throws(SnapshotError) {
        // SQLite can refuse a read-only WAL database after a clean close removed its sidecars.
        // With the store closed and no journal to replay, immutable mode can read the main file alone.
        let useImmutable = !hasSidecars(source)
        let reader = try open(source, flags: SQLITE_OPEN_READONLY, immutable: useImmutable)
        defer { sqlite3_close(reader) }
        let writer = try open(target, flags: SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE)
        defer { sqlite3_close(writer) }

        guard let backup = sqlite3_backup_init(writer, "main", reader, "main") else {
            throw .copyFailed(message(writer))
        }
        let stepResult = sqlite3_backup_step(backup, -1)
        let finishResult = sqlite3_backup_finish(backup)
        guard stepResult == SQLITE_DONE, finishResult == SQLITE_OK else {
            throw .copyFailed("backup step \(stepResult), finish \(finishResult): \(message(writer))")
        }
        if useImmutable, hasSidecars(source) {
            throw .copyFailed("The store was opened during backup. Quit Time Tracker and retry.")
        }
        // The copy is one file, but its header still says WAL (copied from the source page 1), so the first
        // connection that opens it creates -wal and -shm. Open only temporary copies of a snapshot.
    }

    private static func hasSidecars(_ store: URL) -> Bool {
        ["-wal", "-shm", "-journal"].contains { FileManager.default.fileExists(atPath: store.path + $0) }
    }

    /// `VACUUM INTO`: one statement inside one read transaction; the output is compacted and uses a rollback
    /// journal, so it is one file and stays one file until something opens it in WAL mode.
    public static func vacuumInto(from source: URL, to target: URL) throws(SnapshotError) {
        try requireFreeTarget(target)
        let reader = try open(source, flags: SQLITE_OPEN_READONLY)
        defer { sqlite3_close(reader) }
        // SwiftData may finish a WAL checkpoint after its migration context is released.
        sqlite3_busy_timeout(reader, 2_000)
        let quoted = target.path.replacingOccurrences(of: "'", with: "''")
        guard sqlite3_exec(reader, "VACUUM INTO '\(quoted)'", nil, nil, nil) == SQLITE_OK else {
            let reason = message(reader)
            removePartial(target)
            throw .copyFailed(reason)
        }
    }

    /// A failed run leaves no file behind, so a retry is not refused with `targetExists`.
    private static func removePartial(_ target: URL) {
        for suffix in ["", "-journal", "-wal", "-shm"] {
            try? FileManager.default.removeItem(atPath: target.path + suffix)
        }
    }

    private static func requireFreeTarget(_ target: URL) throws(SnapshotError) {
        if FileManager.default.fileExists(atPath: target.path) { throw .targetExists }
    }

    private static func open(_ url: URL, flags: Int32, immutable: Bool = false) throws(SnapshotError) -> OpaquePointer {
        var handle: OpaquePointer?
        let path = immutable ? url.absoluteString + "?immutable=1" : url.path
        let openFlags = immutable ? flags | SQLITE_OPEN_URI : flags
        guard sqlite3_open_v2(path, &handle, openFlags, nil) == SQLITE_OK, let handle else {
            let reason = handle.map(message) ?? "cannot open \(url.lastPathComponent)"
            sqlite3_close(handle)
            throw .openFailed(reason)
        }
        return handle
    }

    private static func message(_ handle: OpaquePointer) -> String {
        String(cString: sqlite3_errmsg(handle))
    }
}
