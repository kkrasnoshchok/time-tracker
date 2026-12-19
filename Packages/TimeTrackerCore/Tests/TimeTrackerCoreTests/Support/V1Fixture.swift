import Foundation

/// The committed v1 disk fixture (`Fixtures/v1`), written once by v1 0.1.1 code (AD-18 tier 3).
/// Tests never open it in place: they copy it into a `TempDirectory` first (E01A-REQ-08).
enum V1Fixture {
    static let storeFiles = ["store.sqlite", "store.sqlite-wal", "store.sqlite-shm"]

    static func directory() throws -> URL {
        guard let fixtures = Bundle.module.url(forResource: "Fixtures", withExtension: nil) else {
            throw CocoaError(.fileNoSuchFile)
        }
        return fixtures.appendingPathComponent("v1", isDirectory: true)
    }

    /// Copies the store files into `directory` and returns the URL of the copied `store.sqlite`.
    @discardableResult
    static func copyStore(to directory: URL, files: [String] = storeFiles) throws -> URL {
        let source = try Self.directory()
        for name in files {
            try FileManager.default.copyItem(
                at: source.appendingPathComponent(name), to: directory.appendingPathComponent(name)
            )
        }
        return directory.appendingPathComponent("store.sqlite")
    }

    static func expected() throws -> V1Expected {
        let data = try Data(contentsOf: try directory().appendingPathComponent("expected.json"))
        return try JSONDecoder().decode(V1Expected.self, from: data)
    }
}

/// `expected.json`: what the generator wrote, recorded from its own objects, not read back from the store.
struct V1Expected: Decodable {
    struct Counts: Decodable, Equatable {
        let entries: Int
        let categories: Int
        let tags: Int
        let tagLinks: Int
    }

    struct Category: Decodable, Equatable {
        let id: UUID
        let name: String
        let colorHex: String
        let sortOrder: Int
    }

    struct TagRecord: Decodable, Equatable {
        let id: UUID
        let name: String
    }

    struct Entry: Decodable, Equatable {
        let id: UUID
        let start: String
        let end: String?
        let categoryId: UUID?
        let title: String?
        let notes: String?
        let tagIds: [UUID]
    }

    let sourceTag: String
    let sourceCommit: String
    let counts: Counts
    let runningEntryId: UUID
    let walOnlyEntryIds: [UUID]
    let categories: [Category]
    let tags: [TagRecord]
    let entries: [Entry]
}

/// UTC instants in `expected.json` are ISO 8601 with a `Z` suffix and whole seconds (INV-4).
func fixtureDate(_ text: String) -> Date? {
    try? Date(text, strategy: .iso8601)
}
