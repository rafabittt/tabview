import AppKit
import Combine
import Sparkle

/// In-app updates with Sparkle.
///
/// The feed is `appcast.xml` at the root of the GitHub repository (SUFeedURL in
/// Info.plist); each entry points to the notarized DMG of a GitHub Release and is
/// signed with an EdDSA key that only the maintainer has (SUPublicEDKey).
///
/// Automatic checks are on (SUEnableAutomaticChecks, once a day) and can be turned
/// off in Settings. "Check for Updates…" in the menu-bar menu checks on demand.
///
/// When a scheduled check finds an update, Sparkle doesn't pop its window over what
/// the person is doing: the first item of TabView's menu says so instead (Sparkle's
/// "gentle reminders"), and choosing it brings Sparkle's window for that update. If
/// Sparkle already downloaded it in the background, the same item installs it and
/// relaunches.
///
/// Debug builds don't start the updater (they'd offer to replace the development
/// copy); `--check-updates` turns it on for testing.
final class Updates: NSObject, ObservableObject {
    static let shared = Updates()

    private(set) var controller: SPUStandardUpdaterController!
    @Published private(set) var notice = UpdateNoticeState()
    /// Sparkle's "install now and relaunch" block for an update downloaded in the background.
    private var installNow: (() -> Void)?

    var updater: SPUUpdater { controller.updater }

    private override init() {
        super.init()
        #if DEBUG
        let start = CommandLine.arguments.contains("--check-updates")
        #else
        let start = !CommandLine.arguments.contains("--render-samples")
        #endif
        controller = SPUStandardUpdaterController(startingUpdater: start, updaterDelegate: self, userDriverDelegate: self)
    }

    /// "Check for Updates…". While an update downloaded in the background waits, it is installed instead.
    func checkForUpdates() {
        NSApp.activate()
        if installNow != nil, notice.isReady {
            installNow?()
            return
        }
        controller.checkForUpdates(nil)
    }

    var canCheck: Bool { updater.canCheckForUpdates || (notice.isReady && installNow != nil) }

    /// The update item at the top of the menu.
    func installFromNotice() {
        if let installNow {
            installNow()
        } else {
            NSApp.activate()
            updater.checkForUpdates()   // Sparkle's window for this version
        }
    }

    /// Mirrors Sparkle's own setting (stored in TabView's defaults).
    var automaticallyChecks: Bool {
        get { updater.automaticallyChecksForUpdates }
        set { objectWillChange.send(); updater.automaticallyChecksForUpdates = newValue }
    }

    private func onMain(_ work: @escaping () -> Void) {
        if Thread.isMainThread { work() } else { DispatchQueue.main.async(execute: work) }
    }

    private static func displayVersion(_ item: SUAppcastItem) -> String {
        item.displayVersionString.isEmpty ? item.versionString : item.displayVersionString
    }
}

// MARK: - SPUUpdaterDelegate

extension Updates: SPUUpdaterDelegate {
    func feedURLString(for updater: SPUUpdater) -> String? {
        #if DEBUG
        // In Debug, TABVIEW_FEED_URL points Sparkle at a test feed.
        return ProcessInfo.processInfo.environment["TABVIEW_FEED_URL"]
        #else
        return nil
        #endif
    }

    /// Downloaded in the background: keep Sparkle's block so one click installs and relaunches.
    /// Sparkle still installs it on quit if it is never used.
    func updater(_ updater: SPUUpdater, willInstallUpdateOnQuit item: SUAppcastItem,
                 immediateInstallationBlock immediateInstallHandler: @escaping () -> Void) -> Bool {
        let version = Self.displayVersion(item)
        onMain {
            self.installNow = immediateInstallHandler
            self.notice.readyToInstall(version: version)
        }
        return true
    }
}

// MARK: - SPUStandardUserDriverDelegate (gentle reminders)

extension Updates: SPUStandardUserDriverDelegate {
    var supportsGentleScheduledUpdateReminders: Bool { true }

    /// Scheduled checks: TabView shows the notice in its menu, no Sparkle window out of nowhere.
    func standardUserDriverShouldHandleShowingScheduledUpdate(_ update: SUAppcastItem, andInImmediateFocus immediateFocus: Bool) -> Bool {
        false
    }

    func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState) {
        // "Check for Updates…" (user-initiated): Sparkle's window is already on screen.
        guard !handleShowingUpdate else { return }
        let version = Self.displayVersion(update)
        onMain { self.notice.found(version: version) }
    }

    func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) {
        onMain { self.notice.sparkleTookOver() }
    }

    func standardUserDriverWillFinishUpdateSession() {
        onMain { self.notice.sparkleTookOver() }
    }
}
