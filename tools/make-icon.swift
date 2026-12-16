#!/usr/bin/env swift
// Draws TabView's app icon (stacked window cards rising from a Dock bar) and writes the
// macOS AppIcon.appiconset. Everything is drawn here with CoreGraphics; no outside art.
// Usage: swift tools/make-icon.swift TabView/Assets.xcassets/AppIcon.appiconset
import AppKit
import CoreGraphics

let output = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.appiconset")
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}
func rounded(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

func drawIcon() -> CGImage {
    let side = 1024
    let ctx = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0, space: srgb,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    // macOS icon grid: an 824 pt rounded square centred on the canvas, with a soft drop shadow.
    let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    let tilePath = rounded(tile, 186)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: color(0x000000, 0.28))
    ctx.addPath(tilePath)
    ctx.setFillColor(color(0x3A5BA8))
    ctx.fillPath()
    ctx.restoreGState()

    // Background: calm dusk gradient, teal at the top to deep indigo at the bottom.
    ctx.saveGState()
    ctx.addPath(tilePath)
    ctx.clip()
    let background = CGGradient(colorsSpace: srgb, colors: [color(0x5FC3C9), color(0x4C7FD0), color(0x3B3F9A)] as CFArray,
                                locations: [0, 0.55, 1])!
    ctx.drawLinearGradient(background, start: CGPoint(x: 512, y: tile.maxY), end: CGPoint(x: 512, y: tile.minY), options: [])
    // A faint glow behind the cards.
    let glow = CGGradient(colorsSpace: srgb, colors: [color(0xFFFFFF, 0.28), color(0xFFFFFF, 0)] as CFArray, locations: [0, 1])!
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 512, y: 600), startRadius: 0,
                           endCenter: CGPoint(x: 512, y: 600), endRadius: 430, options: [])

    // Dock bar near the bottom.
    let dock = CGRect(x: 192, y: 178, width: 640, height: 118)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 18, color: color(0x101040, 0.30))
    ctx.addPath(rounded(dock, 44))
    ctx.setFillColor(color(0xFFFFFF, 0.30))
    ctx.fillPath()
    ctx.restoreGState()
    ctx.addPath(rounded(dock.insetBy(dx: 1.5, dy: 1.5), 43))
    ctx.setStrokeColor(color(0xFFFFFF, 0.45))
    ctx.setLineWidth(3)
    ctx.strokePath()

    // Three app tiles in the Dock; the middle one is the hovered app.
    let tileSize: CGFloat = 78
    let tileColors: [(UInt32, UInt32)] = [(0xFFD36E, 0xF29E4C), (0xFFFFFF, 0xDCE7FF), (0x8EE3B5, 0x3FB98A)]
    for (i, colors) in tileColors.enumerated() {
        let x = dock.midX + CGFloat(i - 1) * 132 - tileSize / 2
        let rect = CGRect(x: x, y: dock.midY - tileSize / 2 + 10, width: tileSize, height: tileSize)
        ctx.saveGState()
        ctx.addPath(rounded(rect, 20))
        ctx.clip()
        let g = CGGradient(colorsSpace: srgb, colors: [color(colors.0), color(colors.1)] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(g, start: CGPoint(x: rect.midX, y: rect.maxY), end: CGPoint(x: rect.midX, y: rect.minY), options: [])
        ctx.restoreGState()
    }
    // The running-app dot under the hovered tile.
    ctx.setFillColor(color(0xFFFFFF, 0.9))
    ctx.fillEllipse(in: CGRect(x: dock.midX - 7, y: dock.minY + 8, width: 14, height: 14))

    // Window cards rising from the hovered tile, back to front.
    let cardSize = CGSize(width: 430, height: 286)
    let cards: [(dx: CGFloat, dy: CGFloat, fill: UInt32, alpha: CGFloat)] = [
        (-58, 120, 0xDCE6FF, 0.55), (-24, 66, 0xEEF3FF, 0.80), (16, 12, 0xFFFFFF, 1.0),
    ]
    for (index, card) in cards.enumerated() {
        let rect = CGRect(x: 512 - cardSize.width / 2 + card.dx, y: 360 + card.dy,
                          width: cardSize.width, height: cardSize.height)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 26, color: color(0x141850, 0.32))
        ctx.addPath(rounded(rect, 34))
        ctx.setFillColor(color(card.fill, card.alpha))
        ctx.fillPath()
        ctx.restoreGState()
        guard index == cards.count - 1 else { continue }

        // Front card: a tiny window: title strip, sidebar, lines, and an accent selection ring.
        ctx.saveGState()
        ctx.addPath(rounded(rect, 34))
        ctx.clip()
        ctx.setFillColor(color(0xEEF2FA))
        ctx.fill(CGRect(x: rect.minX, y: rect.maxY - 58, width: rect.width, height: 58))
        for (i, hex) in [UInt32(0xC9D1E3), 0xC9D1E3, 0xC9D1E3].enumerated() {
            ctx.setFillColor(color(hex))
            ctx.fillEllipse(in: CGRect(x: rect.minX + 30 + CGFloat(i) * 30, y: rect.maxY - 38, width: 18, height: 18))
        }
        ctx.setFillColor(color(0xF3F6FC))
        ctx.fill(CGRect(x: rect.minX, y: rect.minY, width: 112, height: rect.height - 58))
        ctx.setFillColor(color(0x4C7FD0, 0.9))
        ctx.addPath(rounded(CGRect(x: rect.minX + 140, y: rect.maxY - 108, width: 190, height: 26), 13))
        ctx.fillPath()
        for (row, width) in [CGFloat(240), 200, 250, 170].enumerated() {
            ctx.setFillColor(color(0xD5DCEA))
            ctx.addPath(rounded(CGRect(x: rect.minX + 140, y: rect.maxY - 150 - CGFloat(row) * 30, width: width, height: 14), 7))
            ctx.fillPath()
        }
        ctx.restoreGState()
        ctx.addPath(rounded(rect.insetBy(dx: -9, dy: -9), 42))
        ctx.setStrokeColor(color(0xFFFFFF, 0.85))
        ctx.setLineWidth(7)
        ctx.strokePath()
    }
    ctx.restoreGState()
    return ctx.makeImage()!
}

func resized(_ image: CGImage, to pixels: Int) -> CGImage {
    let ctx = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0, space: srgb,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .high
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: pixels, height: pixels))
    return ctx.makeImage()!
}

func writePNG(_ image: CGImage, _ name: String) throws {
    let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!
    try data.write(to: output.appendingPathComponent(name))
}

let master = drawIcon()
var entries: [String] = []
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        try writePNG(resized(master, to: points * scale), name)
        entries.append("""
            { "idiom" : "mac", "scale" : "\(scale)x", "size" : "\(points)x\(points)", "filename" : "\(name)" }
        """)
    }
}
let contents = """
{
  "images" : [
\(entries.joined(separator: ",\n"))
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}

"""
try contents.write(to: output.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)
print("✓ \(output.path)")
