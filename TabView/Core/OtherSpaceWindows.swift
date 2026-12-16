import ApplicationServices
import Darwin
import Foundation

/// Finds an app's windows that the normal Accessibility window list leaves out: windows on
/// other desktops (Spaces) and windows in full screen on their own Space.
///
/// `kAXWindowsAttribute` only reports windows on the current Space. The window server still
/// knows the others, so TabView asks Accessibility for the app's elements one by one, by
/// their internal number, and keeps the ones that are windows. This needs the optional
/// private function `_AXUIElementCreateWithRemoteToken`, looked up at run time; when it is
/// missing, `windows(of:)` returns nothing and TabView shows current-Space windows only.
enum OtherSpaceWindows {
    private typealias Create = @convention(c) (CFData) -> Unmanaged<AXUIElement>?

    private static let create: Create? = {
        // RTLD_DEFAULT: search every image already loaded in the process.
        let everywhere = UnsafeMutableRawPointer(bitPattern: -2)
        guard let symbol = dlsym(everywhere, "_AXUIElementCreateWithRemoteToken") else { return nil }
        return unsafeBitCast(symbol, to: Create.self)
    }()

    static var isAvailable: Bool { create != nil }

    /// How many element numbers to try, and how long the search may take at most.
    static let maximumElementID: UInt64 = 2_000
    static let timeBudget: TimeInterval = 0.15

    /// Window elements of `pid` whose window number is in `wanted`. Stops as soon as all are
    /// found, after `maximumElementID` tries, or when the time budget runs out.
    static func windows(of pid: pid_t, wanted: Set<CGWindowID>) -> [CGWindowID: AXUIElement] {
        guard let create, !wanted.isEmpty else { return [:] }
        let deadline = Date().addingTimeInterval(timeBudget)
        var found: [CGWindowID: AXUIElement] = [:]
        for elementID in 0..<maximumElementID {
            if found.count == wanted.count || Date() > deadline { break }
            guard let element = create(OtherSpaceRules.token(pid: pid, elementID: elementID) as CFData)?.takeRetainedValue() else { continue }
            AXUIElementSetMessagingTimeout(element, AXUIElement.messagingTimeout)
            guard element.string(kAXRoleAttribute) == kAXWindowRole,
                  let number = WindowNumberLookup.windowNumber(of: element),
                  wanted.contains(number), found[number] == nil else { continue }
            found[number] = element
        }
        return found
    }
}

/// Decides when the one-by-one search is worth running and remembers recent misses, so an
/// app with hidden helper windows doesn't pay for the search on every hover.
final class OtherSpaceSearch {
    static let shared = OtherSpaceSearch()

    /// How long a window number that turned out not to be a usable window is skipped.
    static let missMemory: TimeInterval = 60

    private let lock = NSLock()
    private var misses: [pid_t: [CGWindowID: Date]] = [:]
    private var hits: [pid_t: [CGWindowID: AXUIElement]] = [:]

    func windows(of pid: pid_t, wanted: Set<CGWindowID>, now: Date = Date()) -> [CGWindowID: AXUIElement] {
        lock.lock()
        let recent = (misses[pid] ?? [:]).filter { now.timeIntervalSince($0.value) < Self.missMemory }
        let known = hits[pid] ?? [:]
        lock.unlock()

        // Elements found before stay good while they still answer with the same window number.
        var result: [CGWindowID: AXUIElement] = [:]
        for number in wanted {
            if let element = known[number], WindowNumberLookup.windowNumber(of: element) == number {
                result[number] = element
            }
        }
        let ask = wanted.subtracting(recent.keys).subtracting(result.keys)
        if !ask.isEmpty {
            result.merge(OtherSpaceWindows.windows(of: pid, wanted: ask)) { first, _ in first }
        }

        lock.lock()
        var updated = recent
        for number in ask where result[number] == nil { updated[number] = now }
        misses[pid] = updated
        hits[pid] = result
        lock.unlock()
        return result
    }
}

/// How many desktops (Spaces) a window is on, through the optional private function
/// `SLSCopySpacesForWindows` (older name `CGSCopySpacesForWindows`), looked up at run time.
/// A window on another desktop or in full screen is on one; a hidden helper window is on none.
enum WindowSpaces {
    private typealias Connection = @convention(c) () -> Int32
    private typealias CopySpaces = @convention(c) (Int32, Int32, CFArray) -> Unmanaged<CFArray>?

    private static let functions: (connection: Connection, copy: CopySpaces)? = {
        let everywhere = UnsafeMutableRawPointer(bitPattern: -2)
        let connection = dlsym(everywhere, "SLSMainConnectionID") ?? dlsym(everywhere, "CGSMainConnectionID")
        let copy = dlsym(everywhere, "SLSCopySpacesForWindows") ?? dlsym(everywhere, "CGSCopySpacesForWindows")
        guard let connection, let copy else { return nil }
        return (unsafeBitCast(connection, to: Connection.self), unsafeBitCast(copy, to: CopySpaces.self))
    }()

    /// All kinds of desktops: current, other and full screen.
    private static let allSpaces: Int32 = 0x7

    /// Number of desktops `number` is on, or nil when the function is missing.
    static func count(for number: CGWindowID) -> Int? {
        guard let functions else { return nil }
        let list = [NSNumber(value: number)] as CFArray
        guard let spaces = functions.copy(functions.connection(), allSpaces, list)?.takeRetainedValue() else { return 0 }
        return CFArrayGetCount(spaces)
    }
}
