import AppKit
import SwiftUI
import TimeTrackerCore

struct StoreRecoveryView: View {
    let report: RecoveryReport
    let onRestore: () -> Void
    @State private var problem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.x3) {
            Text("Time Tracker couldn’t open your data")
                .typeRole(.body)
            Text(report.details)
                .foregroundStyle(Color.textSecondary)
                .textSelection(.enabled)
            if let snapshot = report.snapshot {
                Text(snapshot.lastPathComponent)
                    .foregroundStyle(Color.textSecondary)
                Button("Restore verified snapshot", action: restore)
                Button("Export snapshot CSV…") {
                    problem = ExportActions.exportCSV { try report.exportCSV() }
                }
            }
            Button("Show store folder") {
                NSWorkspace.shared.activateFileViewerSelecting([report.directory])
            }
            if let problem {
                Text(problem)
                    .foregroundStyle(Color.textSecondary)
                    .textSelection(.enabled)
            }
        }
        .padding(Space.x4)
    }

    private func restore() {
        do {
            try report.restoreLatestSnapshot()
            onRestore()
        } catch {
            problem = error.localizedDescription
        }
    }
}
