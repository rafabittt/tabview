#!/usr/bin/env swift
// Draws TabView's app icon (glass windows fanned out above a Dock bar) and writes the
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
    ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 30, color: color(0x000000, 0.28))
    ctx.addPath(tilePath)
    ctx.setFillColor(color(0x4C7FD0))
    ctx.fillPath()
    ctx.restoreGState()

    // From here on the artwork is laid out on an 82-unit grid over the tile, top-left origin
    // (y grows downward), so the shapes read like the design sketch. Shadow offsets stay in pixels.
    let unit = tile.width / 82
    ctx.saveGState()
    ctx.translateBy(x: tile.minX, y: tile.maxY)
    ctx.scaleBy(x: unit, y: -unit)
    func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: x - 9, y: y - 9, width: w, height: h) }
    func pill(_ rect: CGRect, _ radius: CGFloat) -> CGPath { rounded(rect, radius) }

    // Background: diagonal teal → blue → indigo gradient, with a soft light in the top-left corner.
    ctx.saveGState()
    ctx.addPath(pill(r(9, 9, 82, 82), 186 / unit))
    ctx.clip()
    let background = CGGradient(colorsSpace: srgb, colors: [color(0x62CBD0), color(0x4C7FD0), color(0x3B3F9A)] as CFArray,
                                locations: [0, 0.5, 1])!
    ctx.drawLinearGradient(background, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 82, y: 82), options: [])
    let light = CGGradient(colorsSpace: srgb, colors: [color(0xFFFFFF, 0.35), color(0xFFFFFF, 0)] as CFArray, locations: [0, 1])!
    ctx.drawRadialGradient(light, startCenter: CGPoint(x: 82 * 0.3, y: 82 * 0.18), startRadius: 0,
                           endCenter: CGPoint(x: 82 * 0.3, y: 82 * 0.18), endRadius: 82 * 0.75, options: [])
    ctx.restoreGState()

    let windowShadow = color(0x0A0A40, 0.30)
    func trafficLights(x: CGFloat, y: CGFloat) {
        for (i, hex) in [UInt32(0xFF6159), 0xFFBD2E, 0x28C840].enumerated() {
            ctx.setFillColor(color(hex))
            ctx.fillEllipse(in: CGRect(x: x + CGFloat(i) * 3.2 - 1.05, y: y - 1.05, width: 2.1, height: 2.1))
        }
    }
    func glassWindow(_ rect: CGRect, radius: CGFloat, fill: CGFloat) {
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -15), blur: 30, color: windowShadow)
        ctx.addPath(pill(rect, radius))
        ctx.setFillColor(color(0xFFFFFF, fill))
        ctx.fillPath()
        ctx.restoreGState()
        ctx.addPath(pill(rect, radius))
        ctx.setStrokeColor(color(0xFFFFFF, 0.9))
        ctx.setLineWidth(0.8)
        ctx.strokePath()
    }

    // Two glass windows fanned out behind, pivoting around the hovered Dock tile.
    for angle in [CGFloat(-20), 20] {
        ctx.saveGState()
        ctx.translateBy(x: 50 - 9, y: 72 - 9)
        ctx.rotate(by: angle * .pi / 180)
        ctx.translateBy(x: -(50 - 9), y: -(72 - 9))
        glassWindow(r(33, 26, 34, 25), radius: 3.5, fill: 0.45)
        trafficLights(x: 36.4 - 9, y: 29.4 - 9)
        ctx.restoreGState()
    }

    // Front window: traffic lights, a blue title line and two grey text lines.
    glassWindow(r(31, 24, 38, 28), radius: 3.9, fill: 1)
    trafficLights(x: 34.4 - 9, y: 27.4 - 9)
    for (rect, hex) in [(r(35.6, 34.1, 19.8, 3.1), UInt32(0x4C7FD0)), (r(35.6, 40.2, 27.4, 2.0), 0xB9C3D6),
                        (r(35.6, 45.3, 19.8, 2.0), 0xB9C3D6)] {
        ctx.addPath(pill(rect, rect.height / 2))
        ctx.setFillColor(color(hex))
        ctx.fillPath()
    }

    // Glass Dock bar with three app tiles; the middle one is the hovered app.
    let dock = r(19, 70, 62, 14)
    ctx.addPath(pill(dock, 7))
    ctx.setFillColor(color(0xFFFFFF, 0.28))
    ctx.fillPath()
    ctx.addPath(pill(dock, 7))
    ctx.setStrokeColor(color(0xFFFFFF, 0.55))
    ctx.setLineWidth(0.8)
    ctx.strokePath()
    for (x, colors) in [(CGFloat(27), (UInt32(0xFFB347), UInt32(0xF2853A))), (45, (0xFFFFFF, 0xE7ECF5)), (63, (0x5EDB8F, 0x2FB36A))] {
        let rect = r(x, 72.5, 10, 9)
        ctx.saveGState()
        ctx.addPath(pill(rect, 2.6))
        ctx.clip()
        let g = CGGradient(colorsSpace: srgb, colors: [color(colors.0), color(colors.1)] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(g, start: CGPoint(x: rect.midX, y: rect.minY), end: CGPoint(x: rect.midX, y: rect.maxY), options: [])
        ctx.restoreGState()
    }
    // The running-app dot under the hovered tile.
    ctx.setFillColor(color(0xFFFFFF))
    ctx.fillEllipse(in: CGRect(x: 50 - 9 - 1, y: 82.6 - 9 - 1, width: 2, height: 2))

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
