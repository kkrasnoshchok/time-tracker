import AppKit
import SwiftUI
import TimeTrackerCore

struct StoreRecoveryView: View {
    let report: RecoveryReport
    let onRestore: () -> Void
    @State private var problem: String?
    @State private var confirmingRestore = false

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
                Button("Restore verified snapshot…") { confirmingRestore = true }
                Button("Export snapshot CSV…") {
                    problem = ExportActions.exportCSV { try report.exportCSV() }
                }
            }
            if report.hasPendingRestore {
                Button("Cancel pending restore") {
                    do {
                        try report.cancelPendingRestore()
                        onRestore()
                    } catch {
                        problem = error.localizedDescription
                    }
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
        .alert("Restore verified snapshot", isPresented: $confirmingRestore, presenting: report.snapshotPreview) { _ in
            Button("Restore", role: .destructive, action: restore)
            Button("Cancel", role: .cancel) {}
        } message: { details in
            let timer = details.hasRunningEntry ? "Timer running" : "No running timer"
            Text("\(details.createdAt.formatted()) · \(details.entryCount) entries · \(timer)")
        }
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
