import Foundation

@MainActor
public struct StoreBackups {
    public struct Preview {
        public let url: URL
        public var createdAt: Date { manifest.createdAt }
        public var entryCount: Int { manifest.entryCount }
        public var hasRunningEntry: Bool { manifest.runningEntryID != nil }
        fileprivate let manifest: SnapshotManifest
    }

    private let storeURL: URL
    private let appVersion: String
    private let clock: any TimeProvider

    public init(storeURL: URL, appVersion: String, clock: any TimeProvider) {
        self.storeURL = storeURL
        self.appVersion = appVersion
        self.clock = clock
    }

    private var directory: URL { storeURL.deletingLastPathComponent() }
    private var pending: URL { directory.appendingPathComponent(".pending-restore", isDirectory: true) }

    public func create(in destination: URL) throws -> URL {
        try StoreSnapshotter.create(from: storeURL, in: destination, appVersion: appVersion, clock: clock)
    }

    public func createBeforeInstall(in destination: URL, build: Int) throws -> URL {
        try StoreSnapshotter.create(
            from: storeURL, in: destination, appVersion: appVersion, clock: clock, installBuild: build
        )
    }

    public func preview(_ url: URL) throws -> Preview {
        Preview(url: url, manifest: try StoreSnapshotter.verify(url))
    }

    /// Keep a private, verified copy so the restored data match the preview even if the source changes.
    public func scheduleRestore(_ preview: Preview) throws {
        let files = FileManager.default
        let draft = try StoreSnapshotter.makeWorkDirectory(in: directory)
        defer { try? files.removeItem(at: draft) }
        let manifestURL = preview.url.appendingPathComponent("manifest.json")
        try files.copyItem(at: manifestURL, to: draft.appendingPathComponent("manifest.json"))
        let staged = draft.appendingPathComponent("store.sqlite")
        let copied = try StoreSnapshotter.verifiedRecords(preview.url, stagingCopy: staged)
        guard copied.manifest == preview.manifest, try StoreSnapshotter.verify(draft) == preview.manifest else {
            throw UpgradeError.snapshotMismatch
        }
        try files.moveItem(at: draft, to: pending)
    }

    var hasPendingRestore: Bool { FileManager.default.fileExists(atPath: pending.path) }

    func cancelPendingRestore() throws {
        if hasPendingRestore { try FileManager.default.removeItem(at: pending) }
    }

    /// Called while holding the store lease and before opening a SwiftData container.
    func restorePending(using generation: GenerationSwitch) throws {
        guard hasPendingRestore else { return }
        _ = try StoreSnapshotter.verify(pending)
        if FileManager.default.fileExists(atPath: storeURL.path) {
            _ = try create(in: directory.appendingPathComponent("Snapshots", isDirectory: true))
        }
        try generation.restore(snapshot: pending)
        try cancelPendingRestore()
    }
}
