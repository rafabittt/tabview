import AppKit
import ApplicationServices

/// What TabView can do to a window, all through public Accessibility calls.
enum WindowActions {
    private static let queue = DispatchQueue(label: "io.github.rafabittt.tabview.actions", qos: .userInteractive)

    /// Brings exactly this window to the front: unhide the app, restore the window if it is
    /// minimized, make the app frontmost, then raise the window and make it main.
    static func focus(_ window: WindowEntry, of app: NSRunningApplication) {
        NSApp.yieldActivation(to: app)
        queue.async {
            if app.isHidden { app.unhide() }
            if window.isMinimized {
                window.element.set(kAXMinimizedAttribute, kCFBooleanFalse)
            }
            if window.isOnOtherSpace {
                // A window on another desktop or in full screen. Activating the app from code
                // doesn't change desktops, but clicking its Dock icon does, to the desktop of
                // the app's main window. So: make this window the main one, then press the icon.
                raise(window.element)
                if !pressDockIcon(of: app) { app.activate(options: []) }
                queue.asyncAfter(deadline: .now() + 0.45) { raise(window.element) }
                return
            }
            let appElement = AXUIElement.application(app.processIdentifier)
            appElement.set(kAXFrontmostAttribute, kCFBooleanTrue)
            app.activate(options: [])
            raise(window.element)
            // Apps that activate cooperatively sometimes put their previous key window back
            // on top while they come forward; raising once more settles it.
            queue.asyncAfter(deadline: .now() + 0.12) { raise(window.element) }
        }
    }

    /// Presses the app's icon in the Dock, as a click would. Returns false when it isn't found.
    private static func pressDockIcon(of app: NSRunningApplication) -> Bool {
        guard let target = app.bundleURL?.standardizedFileURL,
              let dock = NSRunningApplication.runningApplications(withBundleIdentifier: DockWatcher.dockBundleID).first else {
            return false
        }
        let dockElement = AXUIElement.application(dock.processIdentifier)
        for list in dockElement.elements(kAXChildrenAttribute) where list.string(kAXRoleAttribute) == kAXListRole {
            for item in list.elements(kAXChildrenAttribute) {
                if item.url(kAXURLAttribute)?.standardizedFileURL == target {
                    return item.perform(kAXPressAction)
                }
            }
        }
        return false
    }

    /// Presses the window's close button. Returns at once; the outcome shows up in the next listing.
    static func close(_ window: WindowEntry) {
        queue.async {
            if let button = window.element.element(kAXCloseButtonAttribute) {
                button.perform(kAXPressAction)
            }
        }
    }

    /// Presses the window's minimize button, or sets it minimized when there is no button.
    static func minimize(_ window: WindowEntry) {
        queue.async {
            if let button = window.element.element(kAXMinimizeButtonAttribute), button.perform(kAXPressAction) {
                return
            }
            window.element.set(kAXMinimizedAttribute, kCFBooleanTrue)
        }
    }

    private static func raise(_ element: AXUIElement) {
        element.set(kAXMainAttribute, kCFBooleanTrue)
        element.perform(kAXRaiseAction)
    }
}
