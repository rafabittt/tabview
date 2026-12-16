import AppKit
import ApplicationServices
import Combine

/// The two permissions TabView needs, with their live status.
final class Permissions: ObservableObject {
    static let shared = Permissions()

    @Published private(set) var accessibility = AXIsProcessTrusted()
    @Published private(set) var screenRecording = CGPreflightScreenCaptureAccess()

    private var fastPolls = 0
    private var timer: Timer?
    private var token: NSObjectProtocol?

    private init() {
        // Posted by the system when the Accessibility list in System Settings changes.
        token = DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("com.apple.accessibility.api"), object: nil, queue: .main) { [weak self] _ in
            // The new state lands a moment after the notification.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self?.refresh() }
        }
        scheduleSlowPolling()
    }

    func refresh() {
        let ax = AXIsProcessTrusted()
        let sr = CGPreflightScreenCaptureAccess()
        if ax != accessibility { accessibility = ax }
        if sr != screenRecording { screenRecording = sr }
    }

    /// Checks every second while onboarding or Settings is open.
    func beginFastPolling() {
        fastPolls += 1
        restartTimer(interval: 1)
    }

    func endFastPolling() {
        fastPolls = max(0, fastPolls - 1)
        if fastPolls == 0 { scheduleSlowPolling() }
    }

    /// A slow check only while Accessibility is missing, so the app starts working
    /// as soon as it is granted, without a restart. Nothing runs once it is granted.
    private func scheduleSlowPolling() {
        restartTimer(interval: 3)
    }

    private func restartTimer(interval: TimeInterval) {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.refresh()
            if self.fastPolls == 0, self.accessibility {
                self.timer?.invalidate()
                self.timer = nil
            }
        }
        timer?.tolerance = interval / 4
    }

    // MARK: Asking

    /// Shows the system's Accessibility prompt (once per app version) and opens the right pane.
    func requestAccessibility() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        Self.openSettings(.accessibility)
    }

    /// Shows the system's Screen Recording prompt the first time; afterwards opens the pane.
    func requestScreenRecording() {
        if !CGRequestScreenCaptureAccess() {
            Self.openSettings(.screenRecording)
        }
        refresh()
    }

    enum Pane: String {
        case accessibility = "Privacy_Accessibility"
        case screenRecording = "Privacy_ScreenCapture"
    }

    static func openSettings(_ pane: Pane) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane.rawValue)") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Restarts TabView: Screen Recording often only takes effect in a new process.
    static func relaunch() {
        let path = Bundle.main.bundlePath
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        task.arguments = ["-c", "sleep 0.7; /usr/bin/open \"$0\"", path]
        try? task.run()
        NSApp.terminate(nil)
    }
}
