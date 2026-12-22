import AppKit

/// Asks for a star on GitHub, at most three times in all and 30 days apart. TabView can't see whether
/// someone starred the repository (that would need their GitHub sign-in), so it
/// stops asking once they press "Star on GitHub" or "I Already Did".
/// The first day of use is left alone. The rules live in `StarPromptSchedule`.
///
/// TabView has no main window, so the question only comes right after the person
/// used TabView's menu-bar menu, never in the middle of hovering the Dock.
enum StarPrompt {
    static let repository = URL(string: "https://github.com/rafabittt/tabview")!

    private static let firstSeenKey = "starPrompt.firstSeen"
    private static let lastShownKey = "starPrompt.lastShown"
    private static let timesShownKey = "starPrompt.timesShown"
    private static let doneKey = "starPrompt.done"
    /// `--star-prompt` on the command line: shows it the next time the menu closes, ignoring the rules.
    private static let forced = CommandLine.arguments.contains("--star-prompt")
    private static var shownThisRun = false

    private static var schedule: StarPromptSchedule {
        get {
            let defaults = UserDefaults.standard
            let firstSeen = defaults.object(forKey: firstSeenKey) as? Date
            let lastShown = defaults.object(forKey: lastShownKey) as? Date
            return StarPromptSchedule(firstSeen: firstSeen, lastShown: lastShown,
                                      done: defaults.bool(forKey: doneKey),
                                      timesShown: StarPromptSchedule.timesShown(saved: defaults.object(forKey: timesShownKey) as? Int,
                                                                                firstSeen: firstSeen, lastShown: lastShown))
        }
        set {
            let defaults = UserDefaults.standard
            defaults.set(newValue.firstSeen, forKey: firstSeenKey)
            defaults.set(newValue.lastShown, forKey: lastShownKey)
            defaults.set(newValue.done, forKey: doneKey)
            defaults.set(newValue.timesShown, forKey: timesShownKey)
        }
    }

    /// Starts counting the first day of use. Call at launch.
    static func noteLaunch(now: Date = .now) {
        var s = schedule
        if s.firstSeen == nil {
            s.firstSeen = now
            schedule = s
        }
    }

    private static func isDue() -> Bool {
        var s = schedule
        let due = s.isDue(now: .now)
        schedule = s
        return due
    }

    /// Call when TabView's menu closes. `canShow` is checked again just before
    /// showing (permissions in place, no other TabView window open).
    static func showIfDue(canShow: @escaping () -> Bool) {
        guard forced ? !shownThisRun : isDue() else { return }
        // A moment after the menu closes, so the chosen menu item runs first.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            guard forced ? !shownThisRun : isDue(), canShow() else { return }
            shownThisRun = true
            show()
        }
    }

    private static func show() {
        var s = schedule
        s.shown(now: .now)
        schedule = s

        let alert = NSAlert()
        alert.messageText = String(localized: "Enjoying TabView?")
        alert.informativeText = String(localized: "TabView is free and open source. A star on GitHub helps more people find it.")
        alert.addButton(withTitle: String(localized: "Star on GitHub"))
        alert.addButton(withTitle: String(localized: "Not Now"))
        alert.addButton(withTitle: String(localized: "I Already Did"))

        NSApp.activate()
        let answer: StarPromptSchedule.Answer
        switch alert.runModal() {
        case .alertFirstButtonReturn: answer = .star
        case .alertThirdButtonReturn: answer = .alreadyDid
        default: answer = .notNow
        }
        var after = schedule
        after.answered(answer)
        schedule = after
        if answer == .star { NSWorkspace.shared.open(repository) }
    }
}
