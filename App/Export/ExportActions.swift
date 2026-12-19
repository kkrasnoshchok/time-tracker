import AppKit
import TimeTrackerCore
import UniformTypeIdentifiers

/// Save-panel wrappers around the exporters from `TimeTrackerCore`.
@MainActor
enum ExportActions {
    /// Returns the problem text for the caller's error strip, or `nil` when the file
    /// was written or the person cancelled the save panel.
    static func exportCSV(_ rows: [ExportRow]) -> String? {
        exportCSV { CSVExporter.csv(rows) }
    }

    static func exportCSV(_ contents: () throws -> String) -> String? {
        guard let url = askForFile(name: "time-tracker.csv", type: .commaSeparatedText) else { return nil }
        do {
            try contents().write(to: url, atomically: true, encoding: .utf8)
            return nil
        } catch {
            return ExportProblem.message(error)
        }
    }

    private static func askForFile(name: String, type: UTType) -> URL? {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = name
        panel.allowedContentTypes = [type]
        panel.canCreateDirectories = true
        return panel.runModal() == .OK ? panel.url : nil
    }

}
