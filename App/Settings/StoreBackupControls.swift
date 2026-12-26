import AppKit
import SwiftUI
import TimeTrackerCore

struct StoreBackupControls: View {
    @State private var preview: StoreBackups.Preview?
    @State private var message: String?
    @State private var problem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.x2) {
            HStack {
                Button("Create backup…", action: create)
                Button("Restore backup…", action: select)
            }
            if let message { Text(message).typeRole(.caption).textSelection(.enabled) }
            if let problem { ErrorStrip(problem) }
        }
        .alert("Restore backup", isPresented: Binding(
            get: { preview != nil }, set: { if !$0 { preview = nil } }
        ), presenting: preview) { details in
            Button("Restore on next launch", role: .destructive) { restore(details) }
            Button("Cancel", role: .cancel) {}
        } message: { details in
            let timer = details.hasRunningEntry ? "Timer running" : "No running timer"
            Text("""
            \(details.createdAt.formatted()) · \(details.entryCount) entries · \(timer)
            Time Tracker will quit. On next launch it backs up the current store before restoring.
            """)
        }
    }

    private func create() {
        let destination = chooseDirectory(title: "Choose where to save the backup", canCreate: true)
        guard let destination else { return }
        do {
            let url = try AppEnvironment.backups.create(in: destination)
            message = "Backup saved to \(url.path)"
            problem = nil
        } catch {
            problem = error.localizedDescription
        }
    }

    private func select() {
        let source = chooseDirectory(title: "Choose a Time Tracker backup folder", canCreate: false)
        guard let source else { return }
        do {
            preview = try AppEnvironment.backups.preview(source)
            problem = nil
        } catch {
            problem = error.localizedDescription
        }
    }

    private func restore(_ details: StoreBackups.Preview) {
        do {
            try AppEnvironment.backups.scheduleRestore(details)
            NSApp.terminate(nil)
        } catch {
            problem = error.localizedDescription
        }
    }

    private func chooseDirectory(title: String, canCreate: Bool) -> URL? {
        let panel = NSOpenPanel()
        panel.message = title
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = canCreate
        return panel.runModal() == .OK ? panel.url : nil
    }
}
