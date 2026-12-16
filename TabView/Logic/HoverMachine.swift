import Foundation

/// Decides when the preview opens, switches and closes. Pure state: the caller feeds it what
/// the Dock and the pointer are doing, with the current time, and carries out the effect it returns.
///
/// - The hover delay applies only to the first open. Once a preview is showing,
///   moving to another Dock icon switches to it at once.
/// - Leaving the icon starts a short grace period, so the pointer can travel to the panel.
/// - After a dismissal (a click, Esc), the same icon does not reopen until the pointer leaves it.
struct HoverMachine<Item: Equatable> {
    enum Phase: Equatable {
        case idle
        case waiting(Item, until: TimeInterval)
        case showing(Item)
        case leaving(Item, until: TimeInterval)
    }

    enum Effect: Equatable {
        case none
        case show(Item)
        case hide
    }

    var openDelay: TimeInterval
    var grace: TimeInterval

    private(set) var phase: Phase = .idle
    private(set) var hovered: Item?
    private(set) var pointerInPanel = false
    private var suppressed: Item?

    init(openDelay: TimeInterval = 0.25, grace: TimeInterval = 0.15) {
        self.openDelay = max(0, openDelay)
        self.grace = max(0, grace)
    }

    /// The item whose preview is on screen (or about to close).
    var shownItem: Item? {
        switch phase {
        case .showing(let item), .leaving(let item, _): item
        default: nil
        }
    }

    /// When `tick` next needs calling; `nil` when nothing is pending.
    var nextDeadline: TimeInterval? {
        switch phase {
        case .waiting(_, let until), .leaving(_, let until): until
        default: nil
        }
    }

    /// The Dock now highlights `item`, or nothing.
    mutating func dockHover(_ item: Item?, now: TimeInterval) -> Effect {
        hovered = item
        if let suppressed, item != suppressed { self.suppressed = nil }

        guard let item, item != suppressed else {
            switch phase {
            case .waiting:
                phase = .idle
            case .showing(let shown) where !pointerInPanel:
                phase = .leaving(shown, until: now + grace)
            default:
                break
            }
            return .none
        }

        switch phase {
        case .idle, .waiting:
            if case .waiting(let pending, let until) = phase, pending == item {
                return now >= until ? open(item) : .none
            }
            if openDelay == 0 { return open(item) }
            phase = .waiting(item, until: now + openDelay)
            return .none
        case .showing(let shown), .leaving(let shown, _):
            if shown == item {
                phase = .showing(item)
                return .none
            }
            return open(item)
        }
    }

    /// Whether the pointer is over the panel (or the strip between icon and panel).
    mutating func pointer(inPanel inside: Bool, now: TimeInterval) -> Effect {
        pointerInPanel = inside
        switch phase {
        case .leaving(let shown, _) where inside:
            phase = .showing(shown)
        case .showing(let shown) where !inside && hovered != shown:
            phase = .leaving(shown, until: now + grace)
        default:
            break
        }
        return .none
    }

    /// Lets deadlines fire.
    mutating func tick(now: TimeInterval) -> Effect {
        switch phase {
        case .waiting(let item, let until) where now >= until:
            return open(item)
        case .leaving(_, let until) where now >= until:
            phase = .idle
            return .hide
        default:
            return .none
        }
    }

    /// Closes the preview now (a thumbnail or the Dock was clicked, Esc, pause).
    /// The icon under the pointer will not reopen it until the pointer moves to another icon.
    mutating func dismiss() -> Effect {
        let wasActive = phase != .idle
        phase = .idle
        suppressed = hovered
        pointerInPanel = false
        return wasActive ? .hide : .none
    }

    private mutating func open(_ item: Item) -> Effect {
        phase = .showing(item)
        return .show(item)
    }
}
