import Foundation

/// When TabView may ask for a star on GitHub. Only dates and flags, no UI, so the
/// test target can compile it on its own.
///
/// - Never on the first day of use.
/// - At most once a day ("Not Now" asks again on a later day).
/// - Never again after "Star on GitHub" or "I Already Did": TabView can't see
///   whether someone starred the repository, so it takes their word for it.
struct StarPromptSchedule: Equatable {
    var firstSeen: Date?
    var lastShown: Date?
    var done = false

    /// Whether the prompt may be shown at `now`. The first call only starts the
    /// count (sets `firstSeen`) and says no.
    mutating func isDue(now: Date, calendar: Calendar = .current) -> Bool {
        if done { return false }
        guard let firstSeen else {
            self.firstSeen = now
            return false
        }
        if calendar.isDate(firstSeen, inSameDayAs: now) { return false }
        if let lastShown, calendar.isDate(lastShown, inSameDayAs: now) { return false }
        return true
    }

    /// The prompt appears now.
    mutating func shown(now: Date) { lastShown = now }

    enum Answer { case star, notNow, alreadyDid }

    /// The button the person pressed.
    mutating func answered(_ answer: Answer) {
        switch answer {
        case .star, .alreadyDid: done = true
        case .notNow: break   // asks again on a later day
        }
    }
}
