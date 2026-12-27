import AppKit
import Observation
import SwiftUI
import TimeTrackerCore

@MainActor
@Observable
final class PopoverRequest {
    var note: UUID?
}

@MainActor
final class StatusItemController: NSObject {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let popover = NSPopover()
    private let request = PopoverRequest()
    private let model: AppModel
    private var runningID: UUID?
    private var nudge: NSPanel?
    private var nudgeTask: Task<Void, Never>?

    init(model: AppModel, onTogglePalette: @escaping () -> Void) {
        self.model = model
        runningID = model.running?.id
        super.init()
        popover.behavior = .transient
        popover.animates = false
        popover.contentViewController = NSHostingController(rootView: MenuBarContent(
            model: model, onTogglePalette: { [weak self] in
                self?.popover.close()
                onTogglePalette()
            }, request: request, onContentSizeChange: { [weak self] size in
                guard let popover = self?.popover, size.width > 0, size.height > 0,
                      size != popover.contentSize else { return }
                popover.contentSize = size
            }
        ))
        item.button?.target = self
        item.button?.action = #selector(toggle)
        item.button?.imagePosition = .imageLeading
        observe()
    }

    @objc private func toggle() {
        if popover.isShown {
            popover.close()
        } else {
            request.note = nil
            show()
        }
    }

    func openNote() {
        request.note = UUID()
        show()
    }

    private func show() {
        guard let button = item.button else { return }
        hideNudge()
        NSApp.activate(ignoringOtherApps: true)
        if !popover.isShown {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
        popover.contentViewController?.view.window?.makeKey()
    }

    private func observe() {
        withObservationTracking {
            guard let button = item.button else { return }
            let entry = model.running
            let category = entry?.category
            let title = model.menuBarTitle ?? ""
            let label = model.menuBarAccessibilityLabel
            if button.title != title { button.title = title }
            button.setAccessibilityLabel(label)
            let symbol = category?.symbolName ?? (entry == nil ? "clock" : "circle.fill")
            let base = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
                ?? NSImage(systemSymbolName: "circle.fill", accessibilityDescription: nil)
            if let entry, runningID != entry.id { showNudge(entry, from: button) }
            if entry == nil, runningID != nil { hideNudge() }
            runningID = entry?.id
            let image = category.flatMap {
                let tone = CategoryTone(storedHex: $0.colorHex)
                return base?.withSymbolConfiguration(.init(paletteColors: [NSColor(ColorToken.category(tone).color)]))
            } ?? base
            image?.isTemplate = category == nil
            button.image = image
        } onChange: { [weak self] in
            Task { @MainActor in self?.observe() }
        }
    }

    private func showNudge(_ entry: TimeEntry, from button: NSStatusBarButton) {
        guard !popover.isShown, let window = button.window, let screen = window.screen else { return }
        hideNudge()
        let title = entry.title ?? entry.category?.name ?? "timer"
        let hint = if entry.notes?.isEmpty == false { "note saved" } else {
            "Add note \(HotkeyService.shortcutDescription(for: .openNote) ?? "")"
        }
        let content = NSHostingView(rootView: Text("Started \(title) · \(hint)")
            .typeRole(.body).lineLimit(1).padding(Space.x3)
            .background(Color.surfaceCard))
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.contentView = content
        panel.setContentSize(content.fittingSize)
        panel.level = .popUpMenu
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        let anchor = window.convertToScreen(button.convert(button.bounds, to: nil))
        let leftEdge = max(screen.visibleFrame.minX, min(anchor.midX - panel.frame.width / 2,
                                                       screen.visibleFrame.maxX - panel.frame.width))
        panel.setFrameOrigin(NSPoint(x: leftEdge, y: anchor.minY - panel.frame.height - Space.x1))
        nudge = panel
        panel.orderFrontRegardless()
        nudgeTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(3)) } catch { return }
            self?.hideNudge()
        }
    }

    private func hideNudge() {
        nudgeTask?.cancel()
        nudgeTask = nil
        nudge?.orderOut(nil)
        nudge = nil
    }
}
