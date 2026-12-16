import ApplicationServices
import Darwin

/// Maps an Accessibility window to its CoreGraphics window number.
///
/// This is the only private symbol TabView touches, and it is optional: `_AXUIElementGetWindow`
/// is looked up at run time. When it is missing, `windowNumber(of:)` returns `nil` and
/// `WindowMatcher` pairs windows by frame and title instead.
enum WindowNumberLookup {
    private typealias Lookup = @convention(c) (AXUIElement, UnsafeMutablePointer<CGWindowID>) -> AXError

    private static let lookup: Lookup? = {
        // RTLD_DEFAULT: search every image already loaded in the process.
        let everywhere = UnsafeMutableRawPointer(bitPattern: -2)
        guard let symbol = dlsym(everywhere, "_AXUIElementGetWindow") else { return nil }
        return unsafeBitCast(symbol, to: Lookup.self)
    }()

    static var isAvailable: Bool { lookup != nil }

    static func windowNumber(of element: AXUIElement) -> CGWindowID? {
        guard let lookup else { return nil }
        var number: CGWindowID = 0
        guard lookup(element, &number) == .success, number != 0 else { return nil }
        return number
    }
}
