import AppKit
import SwiftUI

/// Draws TabView's panel, Settings and onboarding with made-up content into PNG files
/// (`TabView --render-samples <folder>`). Used for README pictures; it never lists or
/// captures real windows.
enum SampleRenderer {
    static func render(into folder: URL) {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for (name, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
            NSApp.appearance = NSAppearance(named: appearance)
            if let panel = panelImage(appearance: appearance) {
                write(panel, to: folder.appendingPathComponent("sample-panel-\(name).png"))
            }
        }
        NSApp.appearance = NSAppearance(named: .aqua)
        if let image = snapshot(SettingsView().frame(width: 460), size: nil, appearance: .aqua) {
            write(image, to: folder.appendingPathComponent("sample-settings.png"))
        }
        if let image = snapshot(OnboardingView(onDone: {}), size: nil, appearance: .aqua) {
            write(image, to: folder.appendingPathComponent("sample-onboarding.png"))
        }
    }

    // MARK: Panel on a made-up desktop

    private static func panelImage(appearance: NSAppearance.Name) -> CGImage? {
        let model = PreviewModel()
        model.solidBackground = true
        model.appName = "Notebook"
        model.appIcon = NSWorkspace.shared.icon(forFile: "/System/Applications/TextEdit.app")
        let titles = ["Trip plan — Lisbon, May", "Reading list", "Meeting notes 2026-12-14 (product sync, roadmap and hiring)", "Shopping"]
        let tints: [NSColor] = [.systemBlue, .systemOrange, .systemTeal, .systemPink]
        let dummy = AXUIElementCreateApplication(getpid())
        var windows: [WindowEntry] = []
        for (index, title) in titles.enumerated() {
            windows.append(WindowEntry(id: index + 1, windowNumber: nil, element: dummy, title: title,
                                       isMinimized: index == 3, frame: .zero, stackOrder: index, discoveryIndex: index))
            model.images[index + 1] = fakeWindow(tint: tints[index], seed: index, dark: appearance == .darkAqua)
        }
        model.windows = windows
        model.style = .cards(.medium)
        model.layout = PanelLayout.make(count: windows.count, style: model.style, edge: .bottom, maxVisible: 6,
                                        available: CGSize(width: 1400, height: 800))
        model.highlightedID = 2
        model.hoveredID = 2
        guard let layout = model.layout,
              let panel = snapshot(PreviewContent(model: model), size: layout.size, appearance: appearance) else { return nil }

        // Backdrop: a soft gradient, a Dock strip with the hovered icon, the panel above it.
        let scale: CGFloat = 2
        let canvas = CGSize(width: layout.size.width + 160, height: layout.size.height + 170)
        let width = Int(canvas.width * scale), height = Int(canvas.height * scale)
        guard let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        let dark = appearance == .darkAqua
        let colors = dark ? [CGColor(srgbRed: 0.10, green: 0.13, blue: 0.22, alpha: 1), CGColor(srgbRed: 0.22, green: 0.16, blue: 0.30, alpha: 1)]
                          : [CGColor(srgbRed: 0.72, green: 0.84, blue: 0.95, alpha: 1), CGColor(srgbRed: 0.93, green: 0.84, blue: 0.90, alpha: 1)]
        let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: canvas.width, y: canvas.height), options: [])

        let dock = CGRect(x: canvas.width / 2 - 170, y: 12, width: 340, height: 64)
        ctx.setFillColor(dark ? CGColor(gray: 0.2, alpha: 0.75) : CGColor(gray: 1, alpha: 0.55))
        ctx.addPath(CGPath(roundedRect: dock, cornerWidth: 20, cornerHeight: 20, transform: nil))
        ctx.fillPath()
        let iconSize: CGFloat = 46
        let icons = ["/System/Applications/Calendar.app", "/System/Applications/Notes.app", "/System/Applications/TextEdit.app",
                     "/System/Applications/Preview.app", "/System/Applications/Reminders.app"]
        for (i, path) in icons.enumerated() {
            let x = dock.midX + CGFloat(i - 2) * (iconSize + 14) - iconSize / 2
            let rect = CGRect(x: x, y: dock.minY + 9, width: iconSize, height: iconSize)
            if let cg = NSWorkspace.shared.icon(forFile: path).cgImage(forProposedRect: nil, context: nil, hints: nil) {
                ctx.draw(cg, in: rect)
            }
        }
        // The pointer's icon is the centre one.
        let panelRect = CGRect(x: (canvas.width - layout.size.width) / 2, y: dock.maxY + 18,
                               width: layout.size.width, height: layout.size.height)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 28, color: CGColor(gray: 0, alpha: dark ? 0.5 : 0.25))
        ctx.addPath(CGPath(roundedRect: panelRect, cornerWidth: PanelMetrics.cornerRadius, cornerHeight: PanelMetrics.cornerRadius, transform: nil))
        ctx.setFillColor(CGColor(gray: 0.5, alpha: 1))
        ctx.fillPath()
        ctx.restoreGState()
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: panelRect, cornerWidth: PanelMetrics.cornerRadius, cornerHeight: PanelMetrics.cornerRadius, transform: nil))
        ctx.clip()
        ctx.draw(panel, in: panelRect)
        ctx.restoreGState()
        return ctx.makeImage()
    }

    /// A made-up window: title bar, a sidebar and some text lines.
    private static func fakeWindow(tint: NSColor, seed: Int, dark: Bool) -> CGImage? {
        let size = CGSize(width: 640, height: 420)
        guard let ctx = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let base = dark ? CGColor(gray: 0.16, alpha: 1) : CGColor(gray: 0.99, alpha: 1)
        let line = dark ? CGColor(gray: 0.34, alpha: 1) : CGColor(gray: 0.84, alpha: 1)
        ctx.setFillColor(base)
        ctx.fill(CGRect(origin: .zero, size: size))
        ctx.setFillColor(dark ? CGColor(gray: 0.22, alpha: 1) : CGColor(gray: 0.94, alpha: 1))
        ctx.fill(CGRect(x: 0, y: size.height - 52, width: size.width, height: 52))
        for (i, gray) in [0.75, 0.75, 0.75].enumerated() {
            ctx.setFillColor(CGColor(gray: gray, alpha: 1))
            ctx.fillEllipse(in: CGRect(x: 20 + CGFloat(i) * 22, y: size.height - 33, width: 13, height: 13))
        }
        ctx.setFillColor(dark ? CGColor(gray: 0.2, alpha: 1) : CGColor(gray: 0.96, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 150, height: size.height - 52))
        let accent = tint.usingColorSpace(.sRGB)!.cgColor
        ctx.setFillColor(accent.copy(alpha: 0.85)!)
        ctx.addPath(CGPath(roundedRect: CGRect(x: 180, y: size.height - 120, width: 220 + CGFloat(seed * 30), height: 24),
                           cornerWidth: 6, cornerHeight: 6, transform: nil))
        ctx.fillPath()
        for row in 0..<9 {
            let w = CGFloat([380, 410, 300, 420, 360, 250, 400, 330, 280][(row + seed) % 9])
            ctx.setFillColor(line)
            ctx.addPath(CGPath(roundedRect: CGRect(x: 180, y: size.height - 165 - CGFloat(row) * 27, width: w, height: 10),
                               cornerWidth: 5, cornerHeight: 5, transform: nil))
            ctx.fillPath()
        }
        for row in 0..<6 {
            ctx.setFillColor(row == seed % 6 ? accent.copy(alpha: 0.35)! : line.copy(alpha: 0.7)!)
            ctx.addPath(CGPath(roundedRect: CGRect(x: 16, y: size.height - 90 - CGFloat(row) * 30, width: 112, height: 14),
                               cornerWidth: 5, cornerHeight: 5, transform: nil))
            ctx.fillPath()
        }
        return ctx.makeImage()
    }

    // MARK: Helpers

    private static func snapshot<V: View>(_ view: V, size: CGSize?, appearance: NSAppearance.Name) -> CGImage? {
        let host = NSHostingView(rootView: view.environment(\.colorScheme, appearance == .darkAqua ? .dark : .light))
        host.appearance = NSAppearance(named: appearance)
        let fitting = size ?? host.fittingSize
        let window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: fitting.width, height: fitting.height),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: appearance)
        window.backgroundColor = size == nil ? .windowBackgroundColor : .clear
        window.isOpaque = size == nil
        window.contentView = host
        host.frame = NSRect(origin: .zero, size: fitting)
        window.orderFront(nil)
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.4))
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return nil }
        host.cacheDisplay(in: host.bounds, to: rep)
        window.orderOut(nil)
        return rep.cgImage
    }

    private static func write(_ image: CGImage, to url: URL) {
        let rep = NSBitmapImageRep(cgImage: image)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
        print("wrote \(url.path)")
    }
}
