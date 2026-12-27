import AppKit
import SwiftUI
import Testing
@testable import TimeTracker

@MainActor
struct PalettePanelTests {
    @Test func resigningKeyNotifiesTheOwner() {
        let panel = PalettePanel(rootView: EmptyView())
        var closed = 0
        panel.onResignKey = { closed += 1 }

        panel.resignKey()

        #expect(closed == 1)
    }

    @Test func panelShowsAndHidesWithoutAnimation() {
        let panel = PalettePanel(rootView: EmptyView())

        #expect(panel.animationBehavior == .none)
    }

    @Test func resigningKeyWithoutAnOwnerDoesNothing() {
        let panel = PalettePanel(rootView: EmptyView())

        panel.resignKey()

        #expect(panel.onResignKey == nil)
    }

    @Test func openingKeepsTheInitialPanelAnchorDuringLayout() async throws {
        let panel = PalettePanel(rootView: content(height: 130))
        defer { panel.orderOut(nil) }
        let container = try #require(panel.contentView)
        let host = try #require((container.subviews.first ?? container) as? NSHostingView<AnyView>)
        panel.centerOnActiveScreen()
        let initial = panel.frame
        panel.orderFront(nil)
        host.layoutSubtreeIfNeeded()
        #expect(panel.frame == initial)

        // Late SwiftUI measurement must not be allowed to renegotiate the AppKit window frame.
        host.rootView = content(height: 550)
        host.layoutSubtreeIfNeeded()
        for _ in 0..<20 { await Task.yield() }

        #expect(host.sizingOptions.isEmpty)
        #expect(panel.frame == initial)
    }

    private func content(height: CGFloat) -> AnyView {
        AnyView(Text("Palette")
            .frame(width: 640, height: height, alignment: .top)
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top))
    }
}
