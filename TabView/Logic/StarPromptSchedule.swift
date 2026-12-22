import Foundation

/// When TabView may ask for a star on GitHub. Only dates and flags, no UI, so the
/// test target can compile it on its own.
///
/// - Never on the first day of use.
/// - "Not Now" asks again after 30 days, three times in all.
/// - Never again after "Star on GitHub" or "I Already Did": TabView can't see
///   whether someone starred the repository, so it takes their word for it.
struct StarPromptSchedule: Equatable {
    var firstSeen: Date?
    var lastShown: Date?
    var done = false
    /// How many times it has appeared.
    var timesShown = 0

    static let daysBetween = 30
    static let mostTimes = 3

    /// Whether the prompt may be shown at `now`. The first call only starts the
    /// count (sets `firstSeen`) and says no.
    mutating func isDue(now: Date, calendar: Calendar = .current) -> Bool {
        if done || timesShown >= Self.mostTimes { return false }
        guard let firstSeen else {
            self.firstSeen = now
            return false
        }
        if calendar.isDate(firstSeen, inSameDayAs: now) { return false }
        guard let lastShown else { return true }
        guard let next = calendar.date(byAdding: .day, value: Self.daysBetween, to: lastShown) else { return false }
        return now >= next
    }

    /// The prompt appears now.
    mutating func shown(now: Date) {
        lastShown = now
        timesShown += 1
    }

    /// Earlier versions asked once a day and didn't count, so without a saved count
    /// this is the most times they can have asked: once per day after the first.
    static func timesShown(saved: Int?, firstSeen: Date?, lastShown: Date?,
                                  calendar: Calendar = .current) -> Int {
        if let saved { return saved }
        guard let lastShown else { return 0 }
        guard let firstSeen else { return 1 }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: firstSeen),
                                           to: calendar.startOfDay(for: lastShown)).day ?? 1
        return max(1, days)
    }

    enum Answer { case star, notNow, alreadyDid }

    /// The button the person pressed.
    mutating func answered(_ answer: Answer) {
        switch answer {
        case .star, .alreadyDid: done = true
        case .notNow: break   // asks again in 30 days
        }
    }
}
