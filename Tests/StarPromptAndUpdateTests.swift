import Foundation
import Testing

@Suite("When TabView asks for a GitHub star")
struct StarPromptScheduleTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Sao_Paulo")!
        return c
    }()

    func day(_ d: Int, hour: Int = 10) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: d, hour: hour))!
    }

    @Test("The first call only starts counting")
    func firstCallStartsTheCount() {
        var s = StarPromptSchedule()
        do { let due = s.isDue(now: day(1), calendar: calendar); #expect(!due) }
        #expect(s.firstSeen == day(1))
    }

    @Test("Never on the first day of use")
    func notOnTheFirstDay() {
        var s = StarPromptSchedule(firstSeen: day(1, hour: 8))
        do { let due = s.isDue(now: day(1, hour: 23), calendar: calendar); #expect(!due) }
        do { let due = s.isDue(now: day(2, hour: 0), calendar: calendar); #expect(due) }
    }

    @Test("Not Now waits 30 days, three times in all")
    func thirtyDaysThreeTimes() {
        var s = StarPromptSchedule(firstSeen: day(1))
        do { let due = s.isDue(now: day(3), calendar: calendar); #expect(due) }
        s.shown(now: day(3))
        s.answered(.notNow)
        do { let due = s.isDue(now: day(4), calendar: calendar); #expect(!due) }
        do { let due = s.isDue(now: day(33, hour: 9), calendar: calendar); #expect(!due) }
        do { let due = s.isDue(now: day(33), calendar: calendar); #expect(due) }
        s.shown(now: day(33))
        s.shown(now: day(63))
        do { let due = s.isDue(now: day(400), calendar: calendar); #expect(!due) }
    }

    @Test("Earlier versions didn't count: assumes the most they can have asked")
    func earlierVersions() {
        func times(_ saved: Int?, _ last: Date?) -> Int {
            StarPromptSchedule.timesShown(saved: saved, firstSeen: day(1), lastShown: last, calendar: calendar)
        }
        #expect(times(nil, nil) == 0)
        #expect(times(nil, day(2)) == 1)
        #expect(times(nil, day(6)) == 5)
        #expect(times(2, day(60)) == 2)
    }

    @Test("Star on GitHub and I Already Did stop it for good", arguments: [StarPromptSchedule.Answer.star, .alreadyDid])
    func answersThatStop(answer: StarPromptSchedule.Answer) {
        var s = StarPromptSchedule(firstSeen: day(1))
        s.shown(now: day(2))
        s.answered(answer)
        #expect(s.done)
        do { let due = s.isDue(now: day(9), calendar: calendar); #expect(!due) }
    }
}

@Suite("What the menu says about a new version")
struct UpdateNoticeStateTests {
    @Test("Hidden until a scheduled check finds something")
    func startsHidden() {
        let s = UpdateNoticeState()
        #expect(s.phase == .hidden)
        #expect(s.version == nil)
        #expect(!s.isReady)
    }

    @Test("Found, then Sparkle's window takes over and the notice goes away")
    func foundThenTakenOver() {
        var s = UpdateNoticeState()
        s.found(version: "0.2.0")
        #expect(s.phase == .available(version: "0.2.0"))
        s.sparkleTookOver()
        #expect(s.phase == .hidden)
    }

    @Test("A download that is ready stays, and a later find doesn't replace it")
    func readyWins() {
        var s = UpdateNoticeState()
        s.readyToInstall(version: "0.2.0")
        s.found(version: "0.3.0")
        s.sparkleTookOver()
        #expect(s.phase == .ready(version: "0.2.0"))
        #expect(s.isReady)
        #expect(s.version == "0.2.0")
    }
}
