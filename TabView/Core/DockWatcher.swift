import AppKit
import ApplicationServices

/// A running app's icon in the Dock, as the pointer is over it.
struct DockIcon: Equatable {
    /// Stable identity used to tell icons apart: the app bundle path, or the title.
    let key: String
    let title: String
    let bundleURL: URL?
    let isRunning: Bool
    /// The icon's rectangle in Accessibility coordinates; read fresh on every hover,
    /// so magnification and auto-hide are always accounted for.
    let frame: CGRect
}

/// Watches which Dock icon the pointer is over.
///
/// The Dock "selects" the icon under the pointer, and announces it through Accessibility
/// as a selected-children change on its icon list. TabView observes that one notification;
/// it never polls the Dock.
final class DockWatcher {
    var onHover: ((DockIcon?) -> Void)?

    private(set) var isAttached = false
    private var observer: AXObserver?
    private var list: AXUIElement?
    private var dockPID: pid_t?
    private var retry: Timer?
    private var workspaceTokens: [NSObjectProtocol] = []

    static let dockBundleID = "com.apple.dock"

    init() {
        let center = NSWorkspace.shared.notificationCenter
        // The Dock restarts now and then (and after `killall Dock`): attach to the new one.
        workspaceTokens.append(center.addObserver(forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  app.bundleIdentifier == Self.dockBundleID, let self, self.wantsAttachment else { return }
            self.detach()
            self.scheduleRetry(after: 1)
        })
        workspaceTokens.append(center.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  app.bundleIdentifier == Self.dockBundleID, let self else { return }
            self.detach()
            self.onHover?(nil)
        })
    }

    deinit {
        workspaceTokens.forEach(NSWorkspace.shared.notificationCenter.removeObserver)
    }

    private var wantsAttachment = false

    /// Starts watching; keeps retrying every 2 s until the Dock can be reached.
    func start() {
        wantsAttachment = true
        if !attach() { scheduleRetry(after: 2) }
    }

    func stop() {
        wantsAttachment = false
        retry?.invalidate()
        retry = nil
        detach()
    }

    /// The frame of the Dock's icon list in Accessibility coordinates.
    var listFrame: CGRect? { list?.frame }

    private func scheduleRetry(after seconds: TimeInterval) {
        retry?.invalidate()
        retry = Timer.scheduledTimer(withTimeInterval: seconds, repeats: true) { [weak self] timer in
            guard let self, self.wantsAttachment else { timer.invalidate(); return }
            if self.attach() { timer.invalidate(); self.retry = nil }
        }
    }

    @discardableResult
    private func attach() -> Bool {
        guard !isAttached else { return true }
        guard AXIsProcessTrusted(),
              let dock = NSRunningApplication.runningApplications(withBundleIdentifier: Self.dockBundleID).first else { return false }
        let pid = dock.processIdentifier
        let app = AXUIElement.application(pid)
        guard let list = app.elements(kAXChildrenAttribute).first(where: { $0.string(kAXRoleAttribute) == kAXListRole }) else {
            return false
        }
        var created: AXObserver?
        guard AXObserverCreate(pid, dockCallback, &created) == .success, let created else { return false }
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        guard AXObserverAddNotification(created, list, kAXSelectedChildrenChangedNotification as CFString, refcon) == .success else {
            return false
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(created), .commonModes)
        observer = created
        self.list = list
        dockPID = pid
        isAttached = true
        return true
    }

    private func detach() {
        if let observer, let list {
            AXObserverRemoveNotification(observer, list, kAXSelectedChildrenChangedNotification as CFString)
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        }
        observer = nil
        list = nil
        dockPID = nil
        isAttached = false
    }

    fileprivate func selectionChanged() {
        onHover?(currentIcon())
    }

    /// The application icon the Dock currently highlights, if any. Folders, the Trash,
    /// separators and minimized-window tiles are ignored.
    func currentIcon() -> DockIcon? {
        guard let list, let item = list.elements(kAXSelectedChildrenAttribute).first else { return nil }
        let values = item.values([kAXSubroleAttribute, kAXTitleAttribute, kAXURLAttribute, "AXIsApplicationRunning",
                                  kAXPositionAttribute, kAXSizeAttribute])
        guard (values[kAXSubroleAttribute] as? String) == "AXApplicationDockItem",
              let origin = AXUIElement.point(from: values[kAXPositionAttribute]),
              let size = AXUIElement.size(from: values[kAXSizeAttribute]) else { return nil }
        let title = values[kAXTitleAttribute] as? String ?? ""
        var url: URL?
        if let raw = values[kAXURLAttribute] {
            if CFGetTypeID(raw) == CFURLGetTypeID() { url = (raw as! CFURL) as URL } else if let s = raw as? String { url = URL(string: s) }
        }
        let running = (values["AXIsApplicationRunning"] as? NSNumber)?.boolValue ?? true
        let key = url?.standardizedFileURL.path ?? title
        return DockIcon(key: key, title: title, bundleURL: url, isRunning: running,
                        frame: CGRect(origin: origin, size: size))
    }

    /// The running app behind a Dock icon.
    static func runningApp(for icon: DockIcon) -> NSRunningApplication? {
        let apps = NSWorkspace.shared.runningApplications
        if let url = icon.bundleURL?.standardizedFileURL.path,
           let match = apps.first(where: { $0.bundleURL?.standardizedFileURL.path == url }) {
            return match
        }
        return apps.first { $0.activationPolicy == .regular && $0.localizedName == icon.title }
    }
}

private func dockCallback(_ observer: AXObserver, _ element: AXUIElement, _ notification: CFString, _ refcon: UnsafeMutableRawPointer?) {
    guard let refcon else { return }
    Unmanaged<DockWatcher>.fromOpaque(refcon).takeUnretainedValue().selectionChanged()
}
