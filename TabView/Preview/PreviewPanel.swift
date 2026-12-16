import AppKit
import SwiftUI

/// The floating, rounded panel that holds the previews.
///
/// It never becomes key or main and never activates TabView, so the app you are
/// working in keeps keyboard focus. Clicks still reach it (first-mouse is accepted).
final class PreviewPanel: NSPanel {
    private let effect = NSVisualEffectView()

    init(model: PreviewModel) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 200, height: 120),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        isFloatingPanel = true
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        becomesKeyOnlyIfNeeded = true
        acceptsMouseMovedEvents = true
        isMovable = false

        // System material: follows light and dark mode, and turns opaque by itself
        // when Reduce Transparency is on.
        effect.material = .popover
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.maskImage = Self.roundedMask(radius: PanelMetrics.cornerRadius)

        let host = FirstMouseHostingView(rootView: PreviewContent(model: model))
        // The panel's size comes from PanelLayout, not from SwiftUI's ideal size.
        host.sizingOptions = []
        host.frame = effect.bounds
        host.autoresizingMask = [.width, .height]
        effect.addSubview(host)
        contentView = effect
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// A stretchable rounded-rectangle mask; the shadow follows its shape.
    static func roundedMask(radius: CGFloat) -> NSImage {
        let edge = radius * 2 + 1
        let image = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }

    // MARK: Showing and hiding

    private var fadeGeneration = 0

    private var reduceMotion: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    func present(frame: NSRect) {
        fadeGeneration += 1
        setFrame(frame, display: true)
        invalidateShadow()
        if isVisible && alphaValue > 0.99 { return }
        if reduceMotion {
            alphaValue = 1
            orderFrontRegardless()
            return
        }
        if !isVisible { alphaValue = 0 }
        orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.12
            animator().alphaValue = 1
        }
    }

    func dismiss(animated: Bool = true) {
        guard isVisible else { return }
        fadeGeneration += 1
        let generation = fadeGeneration
        guard animated, !reduceMotion else {
            orderOut(nil)
            alphaValue = 1
            return
        }
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.1
            animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            guard let self, self.fadeGeneration == generation else { return }
            self.orderOut(nil)
        })
    }
}

/// Lets the first click on an inactive panel act straight away.
final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
