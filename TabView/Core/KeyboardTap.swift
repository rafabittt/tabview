import AppKit
import CoreGraphics

/// Keys the preview understands.
enum PanelKey {
    case previous, next, choose, dismiss
}

/// Lets the arrow keys, Return and Esc drive the preview without taking keyboard focus
/// from the app you are working in.
///
/// The panel never becomes the key window. Instead, while (and only while) the panel is
/// on screen, a keyboard event tap looks at key presses: arrows, Return and Esc can be
/// taken by the panel, everything else passes through untouched. The tap is switched off
/// the moment the panel closes. Creating it needs the Accessibility permission TabView
/// already has; without it, keyboard control is simply unavailable.
final class KeyboardTap {
    /// Returns `true` when the panel used the key (the key is then not passed on).
    var handler: ((PanelKey) -> Bool)?

    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private(set) var isEnabled = false

    func enable() {
        if tap == nil { create() }
        guard let tap else { return }
        CGEvent.tapEnable(tap: tap, enable: true)
        isEnabled = true
    }

    func disable() {
        isEnabled = false
        if let tap { CGEvent.tapEnable(tap: tap, enable: false) }
    }

    private func create() {
        let mask = CGEventMask(1 << CGEventType.keyDown.rawValue)
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        guard let port = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                           eventsOfInterest: mask, callback: keyCallback, userInfo: refcon) else { return }
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: port, enable: false)
        tap = port
        self.source = source
    }

    fileprivate func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if isEnabled, let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return Unmanaged.passUnretained(event)
        }
        guard isEnabled, type == .keyDown else { return Unmanaged.passUnretained(event) }
        // Shortcuts with ⌘, ⌥ or ⌃ always belong to the app in front.
        let modifiers: CGEventFlags = [.maskCommand, .maskAlternate, .maskControl]
        guard event.flags.intersection(modifiers).isEmpty else { return Unmanaged.passUnretained(event) }
        let key: PanelKey?
        switch event.getIntegerValueField(.keyboardEventKeycode) {
        case 123, 126: key = .previous   // ← ↑
        case 124, 125: key = .next       // → ↓
        case 36, 76: key = .choose       // Return, Enter
        case 53: key = .dismiss          // Esc
        default: key = nil
        }
        guard let key, let handler, handler(key) else { return Unmanaged.passUnretained(event) }
        return nil
    }
}

private func keyCallback(_ proxy: CGEventTapProxy, _ type: CGEventType, _ event: CGEvent, _ refcon: UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? {
    guard let refcon else { return Unmanaged.passUnretained(event) }
    return Unmanaged<KeyboardTap>.fromOpaque(refcon).takeUnretainedValue().handle(type: type, event: event)
}
