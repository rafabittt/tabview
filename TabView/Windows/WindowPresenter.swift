import AppKit
import SwiftUI

/// Opens TabView's two ordinary windows: Settings and the permissions walkthrough.
final class WindowPresenter: NSObject, NSWindowDelegate {
    static let shared = WindowPresenter()

    private var settings: NSWindow?
    private var onboarding: NSWindow?

    func showSettings() {
        if settings == nil {
            settings = makeWindow(title: String(localized: "TabView Settings"), view: SettingsView())
        }
        bringForward(settings)
    }

    func showOnboarding() {
        if onboarding == nil {
            onboarding = makeWindow(title: String(localized: "Welcome to TabView"), view: OnboardingView(onDone: { [weak self] in
                Preferences.shared.finishedOnboarding = true
                self?.onboarding?.close()
            }))
        }
        bringForward(onboarding)
    }

    private func makeWindow<V: View>(title: String, view: V) -> NSWindow {
        let host = NSHostingController(rootView: view)
        let window = NSWindow(contentViewController: host)
        window.title = title
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        Permissions.shared.beginFastPolling()
        return window
    }

    private func bringForward(_ window: NSWindow?) {
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        Permissions.shared.endFastPolling()
        if window === settings { settings = nil }
        if window === onboarding {
            Preferences.shared.finishedOnboarding = true
            onboarding = nil
        }
    }
}
