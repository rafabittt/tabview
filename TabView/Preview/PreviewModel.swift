import AppKit
import Combine

/// What the preview panel shows. Owned by `PreviewController`, read by the SwiftUI views.
final class PreviewModel: ObservableObject {
    @Published var appName = ""
    @Published var appIcon = NSImage()
    @Published var windows: [WindowEntry] = []
    /// Pictures by `WindowEntry.id`.
    @Published var images: [Int: CGImage] = [:]
    @Published var style: PanelStyle = .cards(.medium)
    @Published var layout: PanelLayout?
    /// The card under the mouse; its close and minimize buttons are shown.
    @Published var hoveredID: Int?
    /// The card with the accent ring (follows the mouse, or the arrow keys).
    @Published var highlightedID: Int?
    /// Draws an opaque background instead of the window material (used when rendering sample images).
    var solidBackground = false

    var onChoose: (WindowEntry) -> Void = { _ in }
    var onClose: (WindowEntry) -> Void = { _ in }
    var onMinimize: (WindowEntry) -> Void = { _ in }

    var minimizedCount: Int { windows.filter(\.isMinimized).count }

    func entry(_ id: Int?) -> WindowEntry? {
        guard let id else { return nil }
        return windows.first { $0.id == id }
    }

    func mouseEntered(_ id: Int) {
        hoveredID = id
        highlightedID = id
    }

    func mouseExited(_ id: Int) {
        if hoveredID == id { hoveredID = nil }
        if highlightedID == id { highlightedID = nil }
    }

    /// Moves the ring one card back or forward, wrapping around.
    func moveHighlight(by step: Int) {
        guard !windows.isEmpty else { return }
        let current = windows.firstIndex { $0.id == highlightedID }
        let next: Int
        if let current {
            next = (current + step + windows.count) % windows.count
        } else {
            next = step >= 0 ? 0 : windows.count - 1
        }
        highlightedID = windows[next].id
    }

    func reset() {
        windows = []
        images = [:]
        hoveredID = nil
        highlightedID = nil
        layout = nil
    }
}
