import Darwin
import Foundation

/// Run before opening a container. The lock coordinates upgrade and restore operations in this directory.
@MainActor
struct GenerationSwitch {
    enum Event: Equatable {
        case snapshotted, staged, verified, activating, movedOriginal(String), installed, active
    }

    private enum Phase: String, Codable {
        case snapshotted, staged, verified, activating, active
    }

    private struct Journal: Codable {
        let id: UUID
        var phase: Phase
        var originals: Set<String> = []
        var digest: String?
    }

    let directory: URL
    let appVersion: String
    let clock: any TimeProvider
    let storeName: String

    init(directory: URL, appVersion: String, clock: any TimeProvider, storeName: String = "store.sqlite") {
        self.directory = directory
        self.appVersion = appVersion
        self.clock = clock
        self.storeName = storeName
    }

    private var storeFiles: [String] { [storeName, storeName + "-wal", storeName + "-shm"] }

    private var files: FileManager { .default }
    private var journalURL: URL { directory.appendingPathComponent("upgrade-state.json") }
    private var snapshots: URL { directory.appendingPathComponent("Snapshots", isDirectory: true) }
    private var live: URL { directory.appendingPathComponent(storeName) }

    func upgradeV1(onEvent: (Event) throws -> Void = { _ in }) throws {
        try locked {
            try resume(onEvent: onEvent)
            if try StoreMetadata.compatibility(of: live, with: SchemaV2.self).matches { return }
            let snapshot = try StoreSnapshotter.create(from: live, in: snapshots, appVersion: appVersion, clock: clock)
            try activate(snapshot: snapshot, upgrading: true, onEvent: onEvent)
        }
    }

    func resumePending() throws {
        if exists(journalURL) { try locked { try resume { _ in } } }
    }

    func restore(snapshot: URL, onEvent: (Event) throws -> Void = { _ in }) throws {
        try locked {
            try resume(onEvent: onEvent)
            try activate(snapshot: snapshot, upgrading: false, onEvent: onEvent)
        }
    }

    private func locked(_ body: () throws -> Void) throws {
        let lockURL = directory.appendingPathComponent(".upgrade.lock")
        let descriptor = open(lockURL.path, O_CREAT | O_RDWR | O_NOFOLLOW, S_IRUSR | S_IWUSR)
        guard descriptor >= 0 else { throw UpgradeError.upgradeLock }
        defer { close(descriptor) }
        guard flock(descriptor, LOCK_EX | LOCK_NB) == 0 else { throw UpgradeError.upgradeLock }
        try body()
    }

    private func activate(snapshot: URL, upgrading: Bool, onEvent: (Event) throws -> Void) throws {
        var journal = Journal(id: UUID(), phase: .snapshotted)
        try save(journal)
        try onEvent(.snapshotted)
        let work = attempt(journal)
        try files.createDirectory(at: work, withIntermediateDirectories: false)
        let staged = work.appendingPathComponent("store.sqlite")
        if upgrading {
            try files.moveItem(at: StoreBootstrap.stage(snapshot: snapshot, in: work), to: staged)
        } else {
            _ = try StoreSnapshotter.verifiedRecords(snapshot, stagingCopy: staged)
        }

        journal.phase = .staged
        try save(journal)
        try onEvent(.staged)
        journal.digest = try StoreSnapshotter.digest(of: staged)
        journal.phase = .verified
        try save(journal)
        try onEvent(.verified)

        journal.originals = Set(storeFiles.filter { exists(directory.appendingPathComponent($0)) })
        journal.phase = .activating
        try save(journal)
        try onEvent(.activating)
        try finishActivation(journal, onEvent: onEvent)
    }

    private func resume(onEvent: (Event) throws -> Void) throws {
        guard exists(journalURL) else { return }
        let journal = try JSONDecoder().decode(Journal.self, from: Data(contentsOf: journalURL))
        switch journal.phase {
        case .snapshotted, .staged, .verified:
            try clear(journal)
        case .activating, .active:
            try finishActivation(journal, onEvent: onEvent)
        }
    }

    private func finishActivation(_ journal: Journal, onEvent: (Event) throws -> Void) throws {
        guard let digest = journal.digest, journal.originals.isSubset(of: storeFiles) else {
            throw UpgradeError.invalidJournal
        }
        let previous = directory.appendingPathComponent("Generations", isDirectory: true)
            .appendingPathComponent(journal.id.uuidString, isDirectory: true)
        let staged = attempt(journal).appendingPathComponent("store.sqlite")

        if exists(staged), try StoreSnapshotter.digest(of: staged) == digest {
            try files.createDirectory(at: previous, withIntermediateDirectories: true)
            for name in storeFiles where journal.originals.contains(name) {
                let from = directory.appendingPathComponent(name)
                let to = previous.appendingPathComponent(name)
                if exists(to) {
                    guard !exists(from) else { throw UpgradeError.invalidJournal }
                } else {
                    try files.moveItem(at: from, to: to)
                    try onEvent(.movedOriginal(name))
                }
            }
            guard storeFiles.allSatisfy({ !exists(directory.appendingPathComponent($0)) }) else {
                throw UpgradeError.invalidJournal
            }
            try files.moveItem(at: staged, to: live)
            try onEvent(.installed)
        } else if !exists(staged), exists(live), try StoreSnapshotter.digest(of: live) == digest {
            guard journal.originals.allSatisfy({ exists(previous.appendingPathComponent($0)) }) else {
                throw UpgradeError.invalidJournal
            }
        } else {
            try rollBack(journal, from: previous)
            throw UpgradeError.stagingLost
        }
        var active = journal
        active.phase = .active
        try save(active)
        try onEvent(.active)
        try clear(active)
    }

    private func rollBack(_ journal: Journal, from previous: URL) throws {
        for name in storeFiles where journal.originals.contains(name) {
            let from = previous.appendingPathComponent(name)
            let to = directory.appendingPathComponent(name)
            guard exists(from) != exists(to) else { throw UpgradeError.invalidJournal }
        }
        for name in storeFiles.reversed() where journal.originals.contains(name) {
            let from = previous.appendingPathComponent(name)
            if exists(from) { try files.moveItem(at: from, to: directory.appendingPathComponent(name)) }
        }
        try clear(journal)
    }

    private func attempt(_ journal: Journal) -> URL {
        directory.appendingPathComponent(".upgrade-" + journal.id.uuidString, isDirectory: true)
    }

    private func exists(_ url: URL) -> Bool { files.fileExists(atPath: url.path) }

    private func save(_ journal: Journal) throws {
        try JSONEncoder().encode(journal).write(to: journalURL, options: .atomic)
    }

    private func clear(_ journal: Journal) throws {
        let work = attempt(journal)
        if exists(work) { try files.removeItem(at: work) }
        try files.removeItem(at: journalURL)
    }
}
