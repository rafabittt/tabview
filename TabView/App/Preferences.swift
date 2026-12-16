import AppKit
import Combine
import ServiceManagement

/// TabView's settings, saved in its own UserDefaults.
final class Preferences: ObservableObject {
    static let shared = Preferences()

    private enum Key {
        static let hoverDelay = "hoverDelayMilliseconds"
        static let thumbnailSize = "thumbnailSize"
        static let maxVisible = "maxVisibleThumbnails"
        static let paused = "previewsPaused"
        static let excluded = "excludedBundleIdentifiers"
        static let keyboard = "keyboardControlsPreview"
        static let onboarded = "finishedOnboarding"
    }

    static let hoverDelayRange = 0...1000

    private let defaults: UserDefaults

    @Published var hoverDelayMilliseconds: Int { didSet { defaults.set(hoverDelayMilliseconds, forKey: Key.hoverDelay) } }
    @Published var thumbnailSize: ThumbnailSize { didSet { defaults.set(thumbnailSize.rawValue, forKey: Key.thumbnailSize) } }
    @Published var maxVisibleThumbnails: Int { didSet { defaults.set(maxVisibleThumbnails, forKey: Key.maxVisible) } }
    @Published var isPaused: Bool { didSet { defaults.set(isPaused, forKey: Key.paused) } }
    @Published var exclusions: ExclusionList { didSet { defaults.set(exclusions.bundleIDs, forKey: Key.excluded) } }
    @Published var keyboardControl: Bool { didSet { defaults.set(keyboardControl, forKey: Key.keyboard) } }
    @Published var finishedOnboarding: Bool { didSet { defaults.set(finishedOnboarding, forKey: Key.onboarded) } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [Key.hoverDelay: 250, Key.thumbnailSize: ThumbnailSize.medium.rawValue,
                                     Key.maxVisible: 6, Key.keyboard: true])
        let delay = defaults.integer(forKey: Key.hoverDelay)
        hoverDelayMilliseconds = min(max(delay, Self.hoverDelayRange.lowerBound), Self.hoverDelayRange.upperBound)
        thumbnailSize = ThumbnailSize(rawValue: defaults.string(forKey: Key.thumbnailSize) ?? "") ?? .medium
        maxVisibleThumbnails = min(max(defaults.integer(forKey: Key.maxVisible), PanelMetrics.visibleItemRange.lowerBound),
                                   PanelMetrics.visibleItemRange.upperBound)
        isPaused = defaults.bool(forKey: Key.paused)
        exclusions = ExclusionList(defaults.stringArray(forKey: Key.excluded) ?? [])
        keyboardControl = defaults.bool(forKey: Key.keyboard)
        finishedOnboarding = defaults.bool(forKey: Key.onboarded)
    }
}

/// Open at login, through the system's login item service (shown in System Settings › General › Login Items).
enum LaunchAtLogin {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    /// Returns the resulting state; failures (for example, a copy outside /Applications) leave it off.
    @discardableResult
    static func set(_ enabled: Bool) -> Bool {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            NSLog("TabView: could not change the login item: \(error.localizedDescription)")
        }
        return isEnabled
    }
}
