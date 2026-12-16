import CoreGraphics

/// What the ordering needs to know about a window.
protocol WindowOrderable {
    var isMinimized: Bool { get }
    /// Position in the system's front-to-back window list (0 is frontmost); `nil` when unknown.
    var stackOrder: Int? { get }
    /// Position in the app's own window list, used to break ties.
    var discoveryIndex: Int { get }
}

enum WindowOrdering {
    /// Open windows first, front to back, then minimized windows. Windows with no known
    /// stacking order go after those with one, in the app's own order.
    static func sorted<W: WindowOrderable>(_ windows: [W]) -> [W] {
        windows.sorted { a, b in
            if a.isMinimized != b.isMinimized { return !a.isMinimized }
            switch (a.stackOrder, b.stackOrder) {
            case let (x?, y?) where x != y: return x < y
            case (.some, nil): return true
            case (nil, .some): return false
            default: return a.discoveryIndex < b.discoveryIndex
            }
        }
    }
}

/// A window as seen through Accessibility.
struct AccessibilityWindowFacts: Equatable, Sendable {
    let index: Int
    let title: String
    /// Accessibility coordinates (top-left origin), the same space as CoreGraphics window bounds.
    let frame: CGRect
    /// The window number, when the optional private lookup provided it.
    let knownID: UInt32?
}

/// A window as seen in the CoreGraphics window list.
struct ListedWindowFacts: Equatable, Sendable {
    let id: UInt32
    let title: String?
    let frame: CGRect
    let layer: Int
}

enum WindowMatcher {
    /// Pairs Accessibility windows with window numbers. Uses the direct lookup when it worked,
    /// otherwise a same-frame match (title breaks ties). Each window number is used once.
    static func match(_ axWindows: [AccessibilityWindowFacts], with listed: [ListedWindowFacts]) -> [Int: UInt32] {
        var result: [Int: UInt32] = [:]
        var used = Set<UInt32>()
        let normal = listed.filter { $0.layer == 0 }

        for window in axWindows {
            if let id = window.knownID, !used.contains(id) {
                result[window.index] = id
                used.insert(id)
            }
        }
        for window in axWindows where result[window.index] == nil {
            var best: (id: UInt32, score: Int)?
            for candidate in normal where !used.contains(candidate.id) {
                guard framesMatch(window.frame, candidate.frame) else { continue }
                var score = 2
                if let title = candidate.title, !title.isEmpty, title == window.title { score += 1 }
                if best == nil || score > best!.score { best = (candidate.id, score) }
            }
            if let best {
                result[window.index] = best.id
                used.insert(best.id)
            }
        }
        return result
    }

    static func framesMatch(_ a: CGRect, _ b: CGRect, tolerance: CGFloat = 2) -> Bool {
        abs(a.minX - b.minX) <= tolerance && abs(a.minY - b.minY) <= tolerance
            && abs(a.width - b.width) <= tolerance && abs(a.height - b.height) <= tolerance
    }
}
