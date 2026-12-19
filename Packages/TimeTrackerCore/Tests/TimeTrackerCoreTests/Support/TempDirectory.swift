import Foundation

/// A fresh directory under the system temporary folder, removed when the value goes away (AD-18 disk tier).
final class TempDirectory {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("tt-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    /// A new empty subdirectory, e.g. to hold a second copy of a store.
    func subdirectory(_ name: String) throws -> URL {
        let child = url.appendingPathComponent(name, isDirectory: true)
        try FileManager.default.createDirectory(at: child, withIntermediateDirectories: true)
        return child
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }
}
