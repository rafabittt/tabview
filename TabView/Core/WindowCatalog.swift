import AppKit
import ApplicationServices

/// One window of the hovered app, ready to show and act on.
struct WindowEntry: Identifiable, WindowOrderable {
    /// The window number when known; otherwise a negative stand-in unique within the list.
    let id: Int
    let windowNumber: CGWindowID?
    let element: AXUIElement
    var title: String
    var isMinimized: Bool
    /// Accessibility coordinates.
    let frame: CGRect
    let stackOrder: Int?
    let discoveryIndex: Int
}

/// Lists an app's windows by joining the Accessibility window list (titles, state, actions)
/// with the CoreGraphics window list (window numbers, stacking order, layer).
///
/// Only windows on the current Space and minimized windows are visible this way; that is
/// all v0.1 shows. Call it off the main thread: Accessibility requests can block for up to
/// `AXUIElement.messagingTimeout` per request.
enum WindowCatalog {
    private static let usableSubroles: Set<String> = [kAXStandardWindowSubrole, kAXDialogSubrole]
    private static let minimumSize = CGSize(width: 60, height: 40)

    static func windows(of pid: pid_t, appName: String) -> [WindowEntry] {
        let app = AXUIElement.application(pid)
        let axWindows = app.elements(kAXWindowsAttribute)
        guard !axWindows.isEmpty else { return [] }

        let listed = listedWindows(of: pid)
        let listedByID = Dictionary(listed.map { ($0.facts.id, $0) }, uniquingKeysWith: { first, _ in first })

        struct Candidate { let element: AXUIElement; let facts: AccessibilityWindowFacts; let minimized: Bool }
        var candidates: [Candidate] = []
        let attributes = [kAXRoleAttribute, kAXSubroleAttribute, kAXTitleAttribute, kAXMinimizedAttribute,
                          kAXPositionAttribute, kAXSizeAttribute]
        for (index, element) in axWindows.enumerated() {
            let values = element.values(attributes)
            guard (values[kAXRoleAttribute] as? String) == kAXWindowRole,
                  let subrole = values[kAXSubroleAttribute] as? String, usableSubroles.contains(subrole),
                  let origin = AXUIElement.point(from: values[kAXPositionAttribute]),
                  let size = AXUIElement.size(from: values[kAXSizeAttribute]) else { continue }
            let minimized = (values[kAXMinimizedAttribute] as? NSNumber)?.boolValue ?? false
            guard minimized || (size.width >= minimumSize.width && size.height >= minimumSize.height) else { continue }
            let facts = AccessibilityWindowFacts(index: index, title: values[kAXTitleAttribute] as? String ?? "",
                                                 frame: CGRect(origin: origin, size: size),
                                                 knownID: WindowNumberLookup.windowNumber(of: element))
            candidates.append(Candidate(element: element, facts: facts, minimized: minimized))
        }

        let numbers = WindowMatcher.match(candidates.map(\.facts), with: listed.map(\.facts))
        var entries: [WindowEntry] = []
        for candidate in candidates {
            let number = numbers[candidate.facts.index]
            let info = number.flatMap { listedByID[$0] }
            // Skip what the window server says is not a normal, visible window.
            if let info, info.facts.layer != 0 || info.alpha <= 0 { continue }
            let title = TitleText.display(title: candidate.facts.title.isEmpty ? info?.facts.title : candidate.facts.title,
                                          appName: appName)
            entries.append(WindowEntry(id: number.map(Int.init) ?? -(candidate.facts.index + 1),
                                       windowNumber: number, element: candidate.element, title: title,
                                       isMinimized: candidate.minimized, frame: candidate.facts.frame,
                                       stackOrder: info?.order, discoveryIndex: candidate.facts.index))
        }
        return WindowOrdering.sorted(entries)
    }

    private struct Listed { let facts: ListedWindowFacts; let alpha: Double; let order: Int }

    /// The app's windows from the window server, front to back.
    private static func listedWindows(of pid: pid_t) -> [Listed] {
        guard let raw = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return []
        }
        var result: [Listed] = []
        for (order, info) in raw.enumerated() {
            guard (info[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == pid,
                  let number = (info[kCGWindowNumber as String] as? NSNumber)?.uint32Value,
                  let boundsDict = info[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: boundsDict) else { continue }
            let layer = (info[kCGWindowLayer as String] as? NSNumber)?.intValue ?? 0
            let alpha = (info[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1
            let title = info[kCGWindowName as String] as? String
            result.append(Listed(facts: ListedWindowFacts(id: number, title: title, frame: bounds, layer: layer),
                                 alpha: alpha, order: order))
        }
        return result
    }
}
