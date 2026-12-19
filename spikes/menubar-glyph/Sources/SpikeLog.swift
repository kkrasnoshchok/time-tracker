import Foundation

/// Appends one line per event to /tmp/tt-spike-menubar/log.txt. Never touches the real store (INV-12).
enum SpikeLog {
    static func write(_ event: String, _ detail: String = "") {
        let line = LogLine.format(date: Date(), event: event, detail: detail) + "\n"
        let fm = FileManager.default
        try? fm.createDirectory(atPath: SpikeConstants.logDirectory, withIntermediateDirectories: true)
        if !fm.fileExists(atPath: SpikeConstants.logPath) {
            fm.createFile(atPath: SpikeConstants.logPath, contents: nil)
        }
        guard let handle = FileHandle(forWritingAtPath: SpikeConstants.logPath) else { return }
        defer { try? handle.close() }
        _ = try? handle.seekToEnd()
        try? handle.write(contentsOf: Data(line.utf8))
    }
}
