import AppKit
import ApplicationServices

/// While a preview is open, listens to that one app for windows being created, closed,
/// minimized, restored or renamed, so the panel stays current without polling.
/// Only one app is observed at a time, and the observer is removed when the panel closes.
final class AppWindowObserver {
    private let observer: AXObserver
    private let app: AXUIElement
    private var watched: [AXUIElement] = []
    private let onChange: () -> Void

    private static let appNotifications = [kAXWindowCreatedNotification, kAXWindowMiniaturizedNotification,
                                           kAXWindowDeminiaturizedNotification, kAXTitleChangedNotification,
                                           kAXUIElementDestroyedNotification]
    private static let windowNotifications = [kAXUIElementDestroyedNotification, kAXWindowMiniaturizedNotification,
                                              kAXWindowDeminiaturizedNotification, kAXTitleChangedNotification]

    init?(pid: pid_t, onChange: @escaping () -> Void) {
        var created: AXObserver?
        guard AXObserverCreate(pid, windowCallback, &created) == .success, let created else { return nil }
        observer = created
        app = AXUIElement.application(pid)
        self.onChange = onChange
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        for name in Self.appNotifications {
            AXObserverAddNotification(observer, app, name as CFString, refcon)
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
    }

    /// Also listens to each listed window directly; some apps only report changes there.
    func watch(_ windows: [AXUIElement]) {
        unwatchWindows()
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        for window in windows {
            for name in Self.windowNotifications {
                AXObserverAddNotification(observer, window, name as CFString, refcon)
            }
        }
        watched = windows
    }

    func invalidate() {
        unwatchWindows()
        for name in Self.appNotifications {
            AXObserverRemoveNotification(observer, app, name as CFString)
        }
        CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
    }

    private func unwatchWindows() {
        for window in watched {
            for name in Self.windowNotifications {
                AXObserverRemoveNotification(observer, window, name as CFString)
            }
        }
        watched = []
    }

    fileprivate func fire() { onChange() }
}

private func windowCallback(_ observer: AXObserver, _ element: AXUIElement, _ notification: CFString, _ refcon: UnsafeMutableRawPointer?) {
    guard let refcon else { return }
    Unmanaged<AppWindowObserver>.fromOpaque(refcon).takeUnretainedValue().fire()
}
