import AppKit
import SwiftUI

@MainActor
let spikeConfig = SpikeConfig.parse(arguments: CommandLine.arguments)

struct SpikeMenu: View {
    var body: some View {
        // Disabled header line: tells the author which variant this menu bar item is.
        Text("\(spikeConfig.mode.rawValue) / \(spikeConfig.glyph.rawValue)")
        Divider()
        Button("Request notification permission") { Actions.requestNotificationPermission() }
        Button("Post notification") { Actions.postNotification() }
        Divider()
        Button("Register login item") { Actions.registerLoginItem() }
        Button("Unregister login item") { Actions.unregisterLoginItem() }
        Divider()
        Button("Quit") { NSApplication.shared.terminate(nil) }
    }
}

final class SpikeDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?

    @MainActor
    func applicationDidFinishLaunching(_ notification: Notification) {
        Actions.logLaunch(spikeConfig)
        if CommandLine.arguments.contains("--probe") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { Probe.run(spikeConfig) }
        }
        if CommandLine.arguments.contains("--login-probe") {
            // No dialog expected: register, log, unregister, log. Logout/login stays an author step.
            Actions.registerLoginItem()
            Actions.unregisterLoginItem()
        }
        if CommandLine.arguments.contains("--notif-status") {
            // Reads the current authorization without prompting.
            Actions.logNotificationSettings()
        }
        guard spikeConfig.mode == .statusitem else { return }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = Glyph.image(for: spikeConfig.glyph)
        let menu = NSMenu()
        let header = NSMenuItem(title: "\(spikeConfig.mode.rawValue) / \(spikeConfig.glyph.rawValue)", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        menu.addItem(.separator())
        for (title, action) in [
            ("Request notification permission", #selector(requestNotification)),
            ("Post notification", #selector(postNotification)),
            ("Register login item", #selector(registerLogin)),
            ("Unregister login item", #selector(unregisterLogin)),
        ] {
            let mi = NSMenuItem(title: title, action: action, keyEquivalent: "")
            mi.target = self
            menu.addItem(mi)
        }
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.menu = menu
        statusItem = item
        SpikeLog.write("statusitem.installed", "isTemplate=\(item.button?.image?.isTemplate ?? true)")
    }

    @MainActor @objc private func requestNotification() { Actions.requestNotificationPermission() }
    @MainActor @objc private func postNotification() { Actions.postNotification() }
    @MainActor @objc private func registerLogin() { Actions.registerLoginItem() }
    @MainActor @objc private func unregisterLogin() { Actions.unregisterLoginItem() }
}

@main
struct TTSpikeApp: App {
    @NSApplicationDelegateAdaptor(SpikeDelegate.self) private var delegate
    @State private var extraInserted = spikeConfig.mode == .extra

    var body: some Scene {
        MenuBarExtra(isInserted: $extraInserted) {
            SpikeMenu()
        } label: {
            switch spikeConfig.glyph {
            case .symbol:
                // Plain SwiftUI: system symbol with a foreground color.
                Image(systemName: "circle.fill").foregroundStyle(Color(nsColor: Glyph.color))
            case .palette:
                // SwiftUI palette rendering mode with an explicit color.
                Image(systemName: "circle.fill")
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(Color(nsColor: Glyph.color))
            case .symbolimage:
                // SF Symbol baked into a non-template NSImage with a palette configuration.
                Image(nsImage: Glyph.symbol())
            case .bitmap:
                Image(nsImage: Glyph.bitmap())
            }
        }
    }
}
