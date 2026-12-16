import AppKit
import Combine

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let prefs = Preferences.shared
    private let permissions = Permissions.shared
    private let previews = PreviewController()
    private var statusItem: NSStatusItem?
    private var subscriptions: Set<AnyCancellable> = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        setUpStatusItem()
        previews.start()

        Publishers.CombineLatest(permissions.$accessibility, prefs.$isPaused)
            .receive(on: RunLoop.main)
            .sink { [weak self] _, _ in self?.updateStatusIcon() }
            .store(in: &subscriptions)

        if !prefs.finishedOnboarding || !permissions.accessibility {
            WindowPresenter.shared.showOnboarding()
        }
    }

    /// Opening TabView again (from Finder or Spotlight) shows Settings, since there is no Dock icon.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { WindowPresenter.shared.showSettings() }
        return true
    }

    // MARK: Menu bar

    private func setUpStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        statusItem = item
        updateStatusIcon()
    }

    private func updateStatusIcon() {
        guard let button = statusItem?.button else { return }
        let symbol: String
        let description: String
        if !permissions.accessibility {
            symbol = "exclamationmark.triangle"
            description = "TabView needs Accessibility permission"
        } else if prefs.isPaused {
            symbol = "rectangle.on.rectangle.slash"
            description = "TabView is paused"
        } else {
            symbol = "rectangle.on.rectangle"
            description = "TabView"
        }
        button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: description)
        button.image?.isTemplate = true
        button.toolTip = description
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let status: String
        if !permissions.accessibility {
            status = "Needs Accessibility permission"
        } else if prefs.isPaused {
            status = "Previews are paused"
        } else if !permissions.screenRecording {
            status = "On — titles only (no Screen Recording)"
        } else {
            status = "On — hover an app in the Dock"
        }
        let header = NSMenuItem(title: status, action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        if !permissions.accessibility || !permissions.screenRecording {
            menu.addItem(item("Set Up Permissions…", #selector(openOnboarding)))
        }
        menu.addItem(.separator())

        let pause = item("Pause Previews", #selector(togglePause))
        pause.state = prefs.isPaused ? .on : .off
        menu.addItem(pause)
        menu.addItem(item("Settings…", #selector(openSettings), key: ","))
        menu.addItem(.separator())
        menu.addItem(item("About TabView", #selector(openAbout)))
        menu.addItem(item("Quit TabView", #selector(quit), key: "q"))
    }

    private func item(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func togglePause() { prefs.isPaused.toggle() }
    @objc private func openSettings() { WindowPresenter.shared.showSettings() }
    @objc private func openOnboarding() { WindowPresenter.shared.showOnboarding() }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func openAbout() {
        NSApp.activate()
        let credits = NSAttributedString(
            string: "Hover an app in the Dock to see its windows.\nFree and open source under the MIT License.",
            attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.secondaryLabelColor])
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
    }
}
