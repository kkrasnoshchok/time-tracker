import Foundation
import SQLite3
import SwiftData
import TimeTrackerCore

// Writes a v1 store through the v1 `TimeStore` API in two phases: phase 1 is checkpointed into store.sqlite when its
// container closes; phase 2 stays only in store.sqlite-wal, and the file set is copied while that container is open.
// expected.json is recorded from the generator's own objects, not read back from the store (E01A-REQ-01..04).
// Usage: V1FixtureGenerator <output-dir> <source-tag> <source-commit>

struct FixedTime: TimeProvider {
    let instant: Date
    func now() -> Date { instant }
}

struct Expected: Encodable {
    struct Counts: Encodable {
        var entries = 0, categories = 0, tags = 0, tagLinks = 0
    }

    struct Category: Encodable {
        let id: UUID, name: String, colorHex: String, sortOrder: Int
    }

    struct TagRecord: Encodable {
        let id: UUID, name: String
    }

    struct Entry: Encodable {
        let id: UUID, start: String, end: String?, categoryId: UUID?, title: String?, notes: String?
        let tagIds: [UUID]
    }

    var sourceTag = "", sourceCommit = ""
    var counts = Counts()
    var runningEntryId = UUID()
    var walOnlyEntryIds: [UUID] = []
    var categories: [Category] = []
    var tags: [TagRecord] = []
    var entries: [Entry] = []
}

func instant(_ text: String) -> Date {
    guard let date = try? Date(text, strategy: .iso8601) else { fatalError("bad instant \(text)") }
    return date
}

func iso(_ date: Date) -> String { date.formatted(.iso8601) }

/// ~2 600 characters: Cyrillic, emoji, quotes, commas, LF and CRLF line breaks.
func longNote() -> String {
    let paragraph = "Длинная заметка 📝 с «кавычками», \"quotes\", запятыми, и переносами.\nВторая строка — тире; "
        + "emoji 👩🏽‍💻🇵🇱 и CRLF:\r\nтретья строка. "
    return String(repeating: paragraph, count: 24)
}

/// Entry UUIDs found in a store file read on its own (a copy without `-wal`), to check where rows live.
func entryIDsInMainFile(_ storeURL: URL) -> Set<UUID> {
    let probeDir = FileManager.default.temporaryDirectory.appendingPathComponent("tt-v1-probe-\(UUID().uuidString)")
    try? FileManager.default.createDirectory(at: probeDir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: probeDir) }
    let copy = probeDir.appendingPathComponent("store.sqlite")
    guard (try? FileManager.default.copyItem(at: storeURL, to: copy)) != nil else { fatalError("probe copy failed") }
    var handle: OpaquePointer?
    guard sqlite3_open_v2(copy.path, &handle, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK else {
        fatalError("cannot open probe copy")
    }
    defer { sqlite3_close(handle) }
    var statement: OpaquePointer?
    guard sqlite3_prepare_v2(handle, "SELECT ZID FROM ZTIMEENTRY", -1, &statement, nil) == SQLITE_OK else {
        fatalError("probe query failed")
    }
    defer { sqlite3_finalize(statement) }
    var ids = Set<UUID>()
    while sqlite3_step(statement) == SQLITE_ROW {
        if sqlite3_column_bytes(statement, 0) == 16, let bytes = sqlite3_column_blob(statement, 0) {
            ids.insert(NSUUID(uuidBytes: bytes.assumingMemoryBound(to: UInt8.self)) as UUID)
        }
    }
    return ids
}

func record(_ entry: TimeEntry) -> Expected.Entry {
    Expected.Entry(
        id: entry.id, start: iso(entry.start), end: entry.end.map(iso), categoryId: entry.category?.id,
        title: entry.title, notes: entry.notes, tagIds: entry.tagList.map(\.id).sorted { $0.uuidString < $1.uuidString }
    )
}

func span(_ start: String, _ end: String) throws -> TimeSpan {
    try TimeSpan(start: instant(start), end: instant(end))
}

let fixedNow = FixedTime(instant: instant("2026-11-02T18:00:00Z"))

/// Phase 1: the bulk of the data. The container is released at the end, so SQLite checkpoints the WAL into
/// store.sqlite when Core Data closes its connection.
@MainActor
func writeBase(storeURL: URL, into expected: inout Expected, tags: inout [UUID: String]) throws {
    let container = try TimeStore.makeContainer(storeURL: storeURL)
    let store = TimeStore(container: container, time: fixedNow)
    var entries: [TimeEntry] = []

    let work = try store.addCategory(name: "Работа", colorHex: "#5B6B7A")
    let deep = try store.addCategory(name: "Deep work 🧠", colorHex: "#4f7a5a")
    let personal = try store.addCategory(name: "Личное", colorHex: "#B5725A")
    let temporary = try store.addCategory(name: "Temp", colorHex: "#8E8E93")

    entries.append(try store.addEntry(
        span: span("2026-11-01T22:30:00Z", "2026-11-02T00:30:00Z"), category: deep,
        title: "Night 🌙 across UTC midnight", tags: [], notes: nil
    ))
    entries.append(try store.addEntry(
        span: span("2026-11-02T07:00:00Z", "2026-11-02T08:30:00Z"), category: work,
        title: "Созвон с клиентом", tags: ["клиент", "звонок"], notes: "Короткая заметка"
    ))
    entries.append(try store.addEntry(
        span: span("2026-11-02T08:30:00Z", "2026-11-02T10:00:00Z"), category: deep,
        title: "Spec — v2 «migration», \"draft\"", tags: ["focus"], notes: longNote()
    ))
    // Allowed overlap with the previous entry; "Клиент" reuses the tag "клиент" (case-insensitive).
    entries.append(try store.addEntry(
        span: span("2026-11-02T09:30:00Z", "2026-11-02T10:15:00Z"), category: personal,
        title: "Обед 🍜", tags: ["focus", "Клиент"], notes: nil, allowOverlap: true
    ))
    entries.append(try store.addEntry(
        span: span("2026-11-02T11:00:00Z", "2026-11-02T12:00:00Z"), category: work,
        title: nil, tags: [], notes: "Без названия, только заметка"
    ))
    let orphan = try store.addEntry(
        span: span("2026-11-02T12:00:00Z", "2026-11-02T12:45:00Z"), category: temporary,
        title: "Orphan entry ✈️", tags: ["émoji🔥"], notes: nil
    )
    entries.append(orphan)
    // v1 has no API that leaves an entry without category (every write takes one, and deleting a category with
    // entries throws). Such rows can still exist, e.g. from a nullify delete rule, so this one record is made by a
    // direct write of the v1 model through the same container, then the emptied category is deleted through
    // TimeStore.
    orphan.category = nil
    try container.mainContext.save()
    try store.deleteCategory(temporary, movingEntriesTo: nil)

    for category in [work, deep, personal] {
        expected.categories.append(.init(
            id: category.id, name: category.name, colorHex: category.colorHex, sortOrder: category.sortOrder
        ))
    }
    for entry in entries {
        expected.entries.append(record(entry))
        for tag in entry.tagList { tags[tag.id] = tag.name }
    }
}

/// Phase 2: a fresh container on the same file writes the last records, which stay only in store.sqlite-wal,
/// and the file set is copied while the container still holds it open.
@MainActor
func writeWALOnly(storeURL: URL, outputDir: URL, into expected: inout Expected, tags: inout [UUID: String]) throws {
    let container = try TimeStore.makeContainer(storeURL: storeURL)
    let store = TimeStore(container: container, time: fixedNow)
    let byName = Dictionary(uniqueKeysWithValues: store.categories().map { ($0.name, $0) })
    guard let work = byName["Работа"], let deep = byName["Deep work 🧠"] else { fatalError("categories missing") }

    let walOnly = try store.addEntry(
        span: span("2026-11-02T13:00:00Z", "2026-11-02T14:00:00Z"), category: work,
        title: "WAL-only запись", tags: ["wal-тег"], notes: nil
    )
    let running = try store.startTimer(
        category: deep, title: "Running ⏱", tags: ["клиент"], startedAt: instant("2026-11-02T17:30:00Z")
    )
    for entry in [walOnly, running] {
        expected.entries.append(record(entry))
        for tag in entry.tagList { tags[tag.id] = tag.name }
    }
    expected.runningEntryId = running.id
    expected.walOnlyEntryIds = [walOnly.id, running.id]

    try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)
    for suffix in ["", "-wal", "-shm"] {
        let target = outputDir.appendingPathComponent("store.sqlite" + suffix)
        try? FileManager.default.removeItem(at: target)
        try FileManager.default.copyItem(at: URL(fileURLWithPath: storeURL.path + suffix), to: target)
    }
    let files = try FileManager.default.contentsOfDirectory(atPath: storeURL.deletingLastPathComponent().path)
    print("store directory holds: \(files.sorted())")
}

@MainActor
func generate(outputDir: URL, sourceTag: String, sourceCommit: String) throws {
    let work = FileManager.default.temporaryDirectory.appendingPathComponent("tt-v1-fixture-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: work) }
    let storeURL = work.appendingPathComponent("store.sqlite")
    var expected = Expected(sourceTag: sourceTag, sourceCommit: sourceCommit)
    var tags: [UUID: String] = [:]

    try writeBase(storeURL: storeURL, into: &expected, tags: &tags)
    let baseIDs = Set(expected.entries.map(\.id))
    let afterBase = entryIDsInMainFile(storeURL)
    guard afterBase == baseIDs else {
        fatalError("checkpoint missed phase-1 rows in store.sqlite: \(afterBase.count)/\(baseIDs.count)")
    }

    try writeWALOnly(storeURL: storeURL, outputDir: outputDir, into: &expected, tags: &tags)
    // Self-check on the copied fixture: the main file alone has every phase-1 row and no WAL-only row.
    let mainOnly = entryIDsInMainFile(outputDir.appendingPathComponent("store.sqlite"))
    guard mainOnly == baseIDs else {
        fatalError("fixture main file holds \(mainOnly.count) rows, want \(baseIDs.count)")
    }

    expected.tags = tags.map { .init(id: $0.key, name: $0.value) }.sorted { $0.name < $1.name }
    expected.counts.entries = expected.entries.count
    expected.counts.categories = expected.categories.count
    expected.counts.tags = expected.tags.count
    expected.counts.tagLinks = expected.entries.reduce(0) { $0 + $1.tagIds.count }

    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    try encoder.encode(expected).write(to: outputDir.appendingPathComponent("expected.json"))
    print("entries=\(expected.counts.entries) categories=\(expected.counts.categories) "
        + "tags=\(expected.counts.tags) tagLinks=\(expected.counts.tagLinks) mainFileEntries=\(mainOnly.count)")
}

let arguments = CommandLine.arguments
guard arguments.count == 4 else {
    print("usage: V1FixtureGenerator <output-dir> <source-tag> <source-commit>")
    exit(2)
}
try MainActor.assumeIsolated {
    try generate(
        outputDir: URL(fileURLWithPath: arguments[1]), sourceTag: arguments[2], sourceCommit: arguments[3]
    )
}
