import Foundation

@MainActor
public struct RecoveryReport {
    public let directory: URL
    public let details: String
    public let snapshot: URL?
    private let storeURL: URL
    private let appVersion: String
    private let clock: any TimeProvider

    init(storeURL: URL, appVersion: String, clock: any TimeProvider, error: any Error) {
        self.storeURL = storeURL
        self.appVersion = appVersion
        self.clock = clock
        directory = storeURL.deletingLastPathComponent()
        details = String(describing: error)
        let snapshots = directory.appendingPathComponent("Snapshots", isDirectory: true)
        let candidates = FileManager.default.enumerator(
            at: snapshots, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles, .skipsSubdirectoryDescendants]
        )
        var latest: (url: URL, date: Date)?
        while let url = candidates?.nextObject() as? URL {
            guard let manifest = try? StoreSnapshotter.verify(url) else { continue }
            if latest.map({ manifest.createdAt >= $0.date }) ?? true {
                latest = (url, manifest.createdAt)
            }
        }
        snapshot = latest?.url
    }

    public func exportCSV() throws -> String {
        guard let snapshot else { throw UpgradeError.missingSnapshot }
        let (_, records) = try StoreSnapshotter.verifiedRecords(snapshot)
        let pairs = records.categories.map { ($0.id, $0.name) }
        let categories = Dictionary(pairs, uniquingKeysWith: { first, _ in first })
        let now = clock.now()
        let rows = records.entries.sorted { $0.start < $1.start }.map { entry in
            ExportRow(
                start: entry.start, end: entry.end,
                durationSeconds: Int(max(0, (entry.end ?? now).timeIntervalSince(entry.start))),
                category: entry.categoryID.flatMap { categories[$0] } ?? "",
                title: entry.title ?? "", notes: entry.notes ?? ""
            )
        }
        return CSVExporter.csv(rows)
    }

    public func restoreLatestSnapshot() throws {
        guard let snapshot else { throw UpgradeError.missingSnapshot }
        let lease = try StoreLease(directory: directory)
        try withExtendedLifetime(lease) {
            let generation = GenerationSwitch(
                directory: directory, appVersion: appVersion, clock: clock, storeName: storeURL.lastPathComponent
            )
            try generation.restore(snapshot: snapshot)
        }
    }
}
