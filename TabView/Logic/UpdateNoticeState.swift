import Foundation

/// What the menu shows about a new version. Only state, no Sparkle and no UI, so the
/// test target can compile it on its own.
///
/// - `available`: a scheduled check found an update and Sparkle let TabView show it
///   gently (no window of its own over what the person is doing). The menu item
///   brings Sparkle's update window, with its usual Install and Relaunch flow.
/// - `ready`: Sparkle already downloaded the update in the background and handed
///   over the block that installs it and relaunches. The menu item runs that block.
struct UpdateNoticeState: Equatable {
    enum Phase: Equatable {
        case hidden
        case available(version: String)
        case ready(version: String)
    }

    private(set) var phase: Phase = .hidden

    var version: String? {
        switch phase {
        case .hidden: return nil
        case .available(let v), .ready(let v): return v
        }
    }

    var isReady: Bool { if case .ready = phase { return true } else { return false } }

    /// A scheduled check found an update. A download that is already ready wins.
    mutating func found(version: String) {
        if isReady { return }
        phase = .available(version: version)
    }

    /// The update is downloaded and can be installed right now.
    mutating func readyToInstall(version: String) {
        phase = .ready(version: version)
    }

    /// Sparkle's own window got the person's attention, or its session ended
    /// (skipped, dismissed, error): the notice is no longer needed. A ready
    /// download stays, because it still installs on quit and the block still works.
    mutating func sparkleTookOver() {
        if case .available = phase { phase = .hidden }
    }
}
