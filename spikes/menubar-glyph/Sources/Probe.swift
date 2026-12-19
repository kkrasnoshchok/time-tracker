import AppKit

/// Screen capture is not available in a headless agent session, so this renders the status item
/// window's view in-process (light and dark appearance) and logs the average opaque pixel color.
/// This is NOT a WindowServer capture: it shows what the app draws, not how the system composites it.
@MainActor
enum Probe {
    static func run(_ config: SpikeConfig) {
        for (index, window) in NSApp.windows.enumerated() where String(describing: type(of: window)).contains("StatusBar") {
            guard let view = window.contentView else { continue }
            for (label, name) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
                window.appearance = NSAppearance(named: name)
                view.appearance = NSAppearance(named: name)
                view.layoutSubtreeIfNeeded()
                view.displayIfNeeded()
                guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { continue }
                view.cacheDisplay(in: view.bounds, to: rep)
                let tag = "\(config.mode.rawValue)-\(config.glyph.rawValue)-\(label)"
                if let png = rep.representation(using: .png, properties: [:]) {
                    try? png.write(to: URL(fileURLWithPath: "\(SpikeConstants.logDirectory)/probe-\(tag)-w\(index).png"))
                }
                let avg = rep.bitmapData.flatMap { data in
                    PixelStats.averageOpaque(rgba: Array(UnsafeBufferPointer(start: data, count: rep.bytesPerRow * rep.pixelsHigh)))
                }
                let hex = avg.map { String(format: "#%02X%02X%02X", $0.r, $0.g, $0.b) } ?? "none"
                SpikeLog.write("probe", "\(tag) win#\(index) visible=\(window.isVisible) screen=\(window.screen != nil) size=\(Int(view.bounds.width))x\(Int(view.bounds.height)) avgOpaque=\(hex)")
            }
        }
    }
}
