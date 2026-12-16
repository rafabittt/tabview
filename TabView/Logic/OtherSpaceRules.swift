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
}
