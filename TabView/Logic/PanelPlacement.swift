import CoreGraphics

/// The screen edge the Dock sits on. TabView supports the three positions macOS offers.
enum DockEdge: String, Equatable, Sendable {
    case bottom, left, right

    /// Thumbnails run along the Dock: in a row for a bottom Dock, in a column for a side Dock.
    var runsHorizontally: Bool { self == .bottom }
}

/// Converts between Accessibility coordinates (origin at the top-left of the primary
/// screen, y grows downwards) and AppKit coordinates (origin at the bottom-left, y grows upwards).
enum ScreenCoordinates {
    static func appKitRect(fromAccessibility rect: CGRect, primaryScreenHeight: CGFloat) -> CGRect {
        CGRect(x: rect.minX, y: primaryScreenHeight - rect.maxY, width: rect.width, height: rect.height)
    }
}

/// Pure geometry for where the preview panel goes. Every rectangle here is in AppKit coordinates.
enum PanelPlacement {
    /// Works out which edge the Dock is on.
    /// - Parameters:
    ///   - dockFrame: the frame of the Dock's icon list, when known. A wide list means a bottom Dock.
    ///   - iconRect: the hovered icon.
    ///   - screenFrame: the full frame of the screen holding the icon.
    ///   - preference: the `orientation` value from the Dock's own preferences, if readable.
    static func dockEdge(dockFrame: CGRect?, iconRect: CGRect, screenFrame: CGRect, preference: String?) -> DockEdge {
        if let dockFrame, dockFrame.width > 0, dockFrame.height > 0 {
            if dockFrame.width >= dockFrame.height { return .bottom }
            return dockFrame.midX < screenFrame.midX ? .left : .right
        }
        switch preference {
        case "left": return .left
        case "right": return .right
        case "bottom": return .bottom
        default: break
        }
        // Last resort: the nearest of the three edges the Dock can use.
        let toLeft = iconRect.midX - screenFrame.minX
        let toRight = screenFrame.maxX - iconRect.midX
        let toBottom = iconRect.midY - screenFrame.minY
        if toBottom <= toLeft && toBottom <= toRight { return .bottom }
        return toLeft <= toRight ? .left : .right
    }

    /// The index of the screen that holds `rect`: the one it overlaps most, or else the nearest one.
    static func screenIndex(for rect: CGRect, screens: [CGRect]) -> Int? {
        guard !screens.isEmpty else { return nil }
        var best: (index: Int, area: CGFloat)?
        for (index, frame) in screens.enumerated() {
            let overlap = frame.intersection(rect)
            guard !overlap.isNull, overlap.width > 0, overlap.height > 0 else { continue }
            let area = overlap.width * overlap.height
            if best == nil || area > best!.area { best = (index, area) }
        }
        if let best { return best.index }
        let center = CGPoint(x: rect.midX, y: rect.midY)
        return screens.indices.min { distance(center, screens[$0]) < distance(center, screens[$1]) }
    }

    /// The panel's origin: centred on the icon, a `gap` away from the Dock, and kept
    /// `margin` inside the screen's visible frame.
    static func origin(panelSize size: CGSize, iconRect icon: CGRect, edge: DockEdge,
                       visibleFrame visible: CGRect, gap: CGFloat = 10, margin: CGFloat = 8) -> CGPoint {
        let minX = visible.minX + margin, maxX = visible.maxX - margin - size.width
        let minY = visible.minY + margin, maxY = visible.maxY - margin - size.height
        switch edge {
        case .bottom:
            let x = clamp(icon.midX - size.width / 2, minX, maxX)
            // Above the icon. If the panel is taller than the room left, pin it to the top.
            let y = min(icon.maxY + gap, max(maxY, icon.maxY))
            return CGPoint(x: x, y: y)
        case .left:
            let y = clamp(icon.midY - size.height / 2, minY, maxY)
            let x = min(icon.maxX + gap, max(maxX, icon.maxX))
            return CGPoint(x: x, y: y)
        case .right:
            let y = clamp(icon.midY - size.height / 2, minY, maxY)
            let x = max(icon.minX - gap - size.width, min(minX, icon.minX - size.width))
            return CGPoint(x: x, y: y)
        }
    }

    /// The strip between the icon and the panel. While the pointer is in it (or in the panel)
    /// the panel stays open, so a slow move from the icon to the panel never closes it.
    static func corridor(iconRect icon: CGRect, panelFrame panel: CGRect, edge: DockEdge) -> CGRect {
        switch edge {
        case .bottom:
            let top = max(panel.minY, icon.maxY)
            return CGRect(x: icon.minX, y: icon.minY, width: icon.width, height: top - icon.minY + 1)
        case .left:
            let right = max(panel.minX, icon.maxX)
            return CGRect(x: icon.minX, y: icon.minY, width: right - icon.minX + 1, height: icon.height)
        case .right:
            let left = min(panel.maxX, icon.minX)
            return CGRect(x: left - 1, y: icon.minY, width: icon.maxX - left + 1, height: icon.height)
        }
    }

    /// Whether the pointer is somewhere that should keep the panel open.
    static func keepsPanelOpen(pointer: CGPoint, iconRect: CGRect, panelFrame: CGRect, edge: DockEdge) -> Bool {
        panelFrame.insetBy(dx: -2, dy: -2).contains(pointer)
            || corridor(iconRect: iconRect, panelFrame: panelFrame, edge: edge).contains(pointer)
    }

    /// Clamps to `[low, high]`; when the range is empty, `low` wins (the panel's leading or bottom edge stays visible).
    static func clamp(_ value: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat {
        guard high >= low else { return low }
        return min(max(value, low), high)
    }

    private static func distance(_ point: CGPoint, _ rect: CGRect) -> CGFloat {
        let dx = max(rect.minX - point.x, 0, point.x - rect.maxX)
        let dy = max(rect.minY - point.y, 0, point.y - rect.maxY)
        return (dx * dx + dy * dy).squareRoot()
    }
}
