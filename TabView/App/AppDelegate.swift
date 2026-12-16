import AppKit
import Combine

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSMenuItemValidation {
    private let prefs = Preferences.shared
    private let permissions = Permissions.shared
    private let previews = PreviewController()
    private let updates = Updates.shared   // starts Sparkle's daily check (Release builds)
    private var statusItem: NSStatusItem?
    private var subscriptions: Set<AnyCancellable> = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        setUpStatusItem()
        previews.start()
        StarPrompt.noteLaunch()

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
            description = String(localized: "TabView needs Accessibility permission")
        } else if prefs.isPaused {
            symbol = "rectangle.on.rectangle.slash"
            description = String(localized: "TabView is paused")
        } else {
            symbol = "rectangle.on.rectangle"
            description = "TabView"
        }
        button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: description)
        button.image?.isTemplate = true
        button.toolTip = description
    }

    /// The star question comes only here, right after the person used TabView's menu.
    func menuDidClose(_ menu: NSMenu) {
        StarPrompt.showIfDue { [weak self] in
            guard let self, self.permissions.accessibility, NSApp.modalWindow == nil else { return false }
            // no About panel, Settings, welcome or Sparkle window open
            return !NSApp.windows.contains { $0.isVisible && $0.styleMask.contains(.titled) }
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        if let version = updates.notice.version {
            menu.addItem(updateItem(version, ready: updates.notice.isReady))
            menu.addItem(.separator())
        }

        let status: String
        if !permissions.accessibility {
            status = String(localized: "Needs Accessibility permission")
        } else if prefs.isPaused {
            status = String(localized: "Previews are paused")
        } else if !permissions.screenRecording {
            status = String(localized: "On — titles only (no Screen Recording)")
        } else {
            status = String(localized: "On — hover an app in the Dock")
        }
        let header = NSMenuItem(title: status, action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        if !permissions.accessibility || !permissions.screenRecording {
            menu.addItem(item(String(localized: "Set Up Permissions…"), #selector(openOnboarding)))
        }
        menu.addItem(.separator())

        let pause = item(String(localized: "Pause Previews"), #selector(togglePause))
        pause.state = prefs.isPaused ? .on : .off
        menu.addItem(pause)
        menu.addItem(item(String(localized: "Settings…"), #selector(openSettings), key: ","))
        menu.addItem(.separator())
        menu.addItem(item(String(localized: "Check for Updates…"), #selector(checkForUpdates)))
        menu.addItem(item(String(localized: "About TabView"), #selector(openAbout)))
        let signature = item("TabView · by rafabittt", #selector(openDeveloperPage))
        signature.toolTip = "github.com/rafabittt"
        menu.addItem(signature)
        menu.addItem(.separator())
        menu.addItem(item(String(localized: "Quit TabView"), #selector(quit), key: "q"))
    }

    /// First item of the menu while a new version waits.
    private func updateItem(_ version: String, ready: Bool) -> NSMenuItem {
        // ready: installs right away; otherwise Sparkle's window opens (hence the "…")
        let title = ready ? String(localized: "Update to \(version) and Restart")
                          : String(localized: "Update to \(version) and Restart…")
        let entry = self.item(title, #selector(installUpdate))
        entry.attributedTitle = NSAttributedString(string: title, attributes: [
            .font: NSFont.systemFont(ofSize: NSFont.menuFont(ofSize: 0).pointSize, weight: .semibold)])
        if #available(macOS 14.4, *) {
            entry.subtitle = ready ? String(localized: "The new version is already downloaded")
                                  : String(localized: "A new version of TabView is available")
        }
        entry.image = NSImage(systemSymbolName: "arrow.down.circle.fill", accessibilityDescription: nil)
        return entry
    }

    private func item(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    /// The menu enables items on its own; "Check for Updates…" waits while Sparkle is busy.
    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        menuItem.action == #selector(checkForUpdates) ? updates.canCheck : true
    }

    @objc private func togglePause() { prefs.isPaused.toggle() }
    @objc private func openSettings() { WindowPresenter.shared.showSettings() }
    @objc private func openOnboarding() { WindowPresenter.shared.showOnboarding() }
    @objc private func quit() { NSApp.terminate(nil) }
    @objc private func checkForUpdates() { updates.checkForUpdates() }
    @objc private func installUpdate() { updates.installFromNotice() }
    @objc private func openDeveloperPage() { NSWorkspace.shared.open(Developer.profile) }

    @objc private func openAbout() {
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(options: [.credits: Self.aboutCredits])
    }

    /// Credits in the system's small font and label colours, with real links.
    static var aboutCredits: NSAttributedString {
        let small = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
        let base: [NSAttributedString.Key: Any] = [.font: small, .foregroundColor: NSColor.secondaryLabelColor]
        let text = NSMutableAttributedString(
            string: String(localized: "Hover an app in the Dock to see its windows.\nFree and open source under the MIT License.") + "\n\n",
            attributes: base)
        var strong = base
        strong[.foregroundColor] = NSColor.labelColor
        text.append(NSAttributedString(string: "TabView · by ", attributes: strong))
        var link = strong
        link[.font] = NSFont.boldSystemFont(ofSize: NSFont.smallSystemFontSize)
        link[.link] = Developer.profile
        text.append(NSAttributedString(string: "rafabittt", attributes: link))
        text.append(NSAttributedString(string: "\n" + String(localized: "Developed by \(Developer.name)") + "\n", attributes: base))
        var repo = base
        repo[.link] = StarPrompt.repository
        text.append(NSAttributedString(string: "github.com/rafabittt/tabview", attributes: repo))
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        text.addAttribute(.paragraphStyle, value: style, range: NSRange(location: 0, length: text.length))
        return text
    }
}

/// Who makes TabView.
enum Developer {
    static let name = "Rafael Bittencourt"
    static let handle = "rafabittt"
    static let profile = URL(string: "https://github.com/rafabittt")!
}
