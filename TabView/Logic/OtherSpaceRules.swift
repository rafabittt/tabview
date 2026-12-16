import CoreGraphics
import Foundation

/// The plain rules behind finding windows on other desktops (see `OtherSpaceWindows`).
enum OtherSpaceRules {
    /// Normal windows the window server lists as off screen that Accessibility didn't report:
    /// the candidates for "on another desktop or in full screen".
    static func missing(listed: [ListedWindowFacts], onScreen: Set<CGWindowID>, seen: Set<CGWindowID>,
                        minimumSize: CGSize) -> Set<CGWindowID> {
        Set(listed.filter { window in
            window.layer == 0 && !onScreen.contains(window.id) && !seen.contains(window.id)
                && window.frame.width >= minimumSize.width && window.frame.height >= minimumSize.height
        }.map(\.id))
    }

    /// Whether an off-screen window sits on some desktop. Apps keep hidden windows that belong
    /// to no desktop (helpers for calls, drag images and the like); those aren't shown. When
    /// the desktop count is unknown (`nil`), the window is kept.
    static func isPlaced(spaceCount: Int?) -> Bool {
        spaceCount.map { $0 > 0 } ?? true
    }

    /// The remote token for one element of one process: process id, a zero, the "coco"
    /// marker, then the element number, all little-endian.
    static func token(pid: Int32, elementID: UInt64) -> Data {
        var data = Data(capacity: 20)
        withUnsafeBytes(of: pid.littleEndian) { data.append(contentsOf: $0) }
        withUnsafeBytes(of: Int32(0).littleEndian) { data.append(contentsOf: $0) }
        withUnsafeBytes(of: Int32(0x636f_636f).littleEndian) { data.append(contentsOf: $0) }
        withUnsafeBytes(of: elementID.littleEndian) { data.append(contentsOf: $0) }
        return data
    }

    /// True when a picture's bytes are (almost) all dark zero: the window server had nothing
    /// drawn for the window. Samples every 97th byte, so it stays fast on large pictures.
    static func looksEmpty(bytes: UnsafeBufferPointer<UInt8>) -> Bool {
        var bright = 0
        var index = 0
        while index < bytes.count {
            if bytes[index] > 8 { bright += 1; if bright >= 10 { return false } }
            index += 97
        }
        return true
    }

    /// Pixel size of a `width` x `height` picture shrunk (never enlarged) to fit `box` points
    /// at `scale` pixels per point, keeping its shape.
    static func fittedPixels(width: Int, height: Int, box: CGSize, scale: CGFloat) -> (width: Int, height: Int) {
        guard width > 0, height > 0, box.width > 0, box.height > 0, scale > 0 else { return (max(width, 1), max(height, 1)) }
        let fit = min(box.width * scale / CGFloat(width), box.height * scale / CGFloat(height), 1)
        return (max(1, Int((CGFloat(width) * fit).rounded())), max(1, Int((CGFloat(height) * fit).rounded())))
    }
}
