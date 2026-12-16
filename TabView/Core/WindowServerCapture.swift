import CoreGraphics
import Darwin
import Foundation

/// Takes a picture of one window straight from the window server, even when the window is on
/// another desktop (Space), in full screen on its own Space, or minimized.
///
/// ScreenCaptureKit refuses windows that are not on the current Space, but the window server
/// keeps their last drawn contents. The optional private function `SLSHWCaptureWindowList`
/// (older name `CGSHWCaptureWindowList`) returns that picture; it is looked up at run time and,
/// when it is missing, `picture(of:)` returns nil and TabView falls back to remembered pictures.
/// It needs the same Screen Recording permission as ScreenCaptureKit.
enum WindowServerCapture {
    private typealias Connection = @convention(c) () -> Int32
    private typealias CaptureList = @convention(c) (Int32, UnsafeMutablePointer<UInt32>, Int32, UInt32) -> Unmanaged<CFArray>?

    private static let functions: (connection: Connection, capture: CaptureList)? = {
        // RTLD_DEFAULT: search every image already loaded in the process.
        let everywhere = UnsafeMutableRawPointer(bitPattern: -2)
        let connection = dlsym(everywhere, "SLSMainConnectionID") ?? dlsym(everywhere, "CGSMainConnectionID")
        let capture = dlsym(everywhere, "SLSHWCaptureWindowList") ?? dlsym(everywhere, "CGSHWCaptureWindowList")
        guard let connection, let capture else { return nil }
        return (unsafeBitCast(connection, to: Connection.self), unsafeBitCast(capture, to: CaptureList.self))
    }()

    static var isAvailable: Bool { functions != nil }

    /// Ignore the screen's clip shape (so off-screen contents are kept) and return the picture
    /// at 1 point = 1 pixel, which is already larger than any thumbnail.
    private static let options: UInt32 = (1 << 11) | (1 << 9)

    /// The window's current picture, or nil when the function is missing, permission is off or
    /// the window server has nothing drawn for it (the picture comes back empty).
    static func picture(of number: CGWindowID) -> CGImage? {
        guard let functions, CGPreflightScreenCaptureAccess() else { return nil }
        var id = UInt32(number)
        guard let list = functions.capture(functions.connection(), &id, 1, options)?.takeRetainedValue(),
              CFArrayGetCount(list) > 0,
              let first = CFArrayGetValueAtIndex(list, 0) else { return nil }
        let image = Unmanaged<CGImage>.fromOpaque(first).takeUnretainedValue()
        guard image.width > 1, image.height > 1, !isEmpty(image) else { return nil }
        return image
    }

    /// `picture(of:)` shrunk to fit `box` points at `scale` pixels per point.
    static func thumbnail(of number: CGWindowID, box: CGSize, scale: CGFloat) -> CGImage? {
        guard let image = picture(of: number) else { return nil }
        let size = OtherSpaceRules.fittedPixels(width: image.width, height: image.height, box: box, scale: scale)
        if size.width >= image.width, size.height >= image.height { return image }
        guard let context = CGContext(data: nil, width: size.width, height: size.height, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
                                          | CGBitmapInfo.byteOrder32Little.rawValue) else { return image }
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: size.width, height: size.height))
        return context.makeImage() ?? image
    }

    private static func isEmpty(_ image: CGImage) -> Bool {
        guard let data = image.dataProvider?.data, let bytes = CFDataGetBytePtr(data) else { return true }
        return OtherSpaceRules.looksEmpty(bytes: UnsafeBufferPointer(start: bytes, count: CFDataGetLength(data)))
    }
}
