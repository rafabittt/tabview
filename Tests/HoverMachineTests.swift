import Testing

@Suite("When the preview opens, switches and closes")
struct HoverMachineTests {
    typealias Machine = HoverMachine<String>

    @Test("The first open waits for the hover delay")
    func firstOpenWaits() {
        var machine = Machine(openDelay: 0.25, grace: 0.15)
        do { let effect = machine.dockHover("Safari", now: 0); #expect(effect == .none) }
        #expect(machine.nextDeadline == 0.25)
        do { let effect = machine.tick(now: 0.2); #expect(effect == .none) }
        do { let effect = machine.tick(now: 0.25); #expect(effect == .show("Safari")) }
        #expect(machine.phase == .showing("Safari"))
    }

    @Test("Zero delay opens at once")
    func zeroDelay() {
        var machine = Machine(openDelay: 0, grace: 0.15)
        do { let effect = machine.dockHover("Mail", now: 0); #expect(effect == .show("Mail")) }
    }

    @Test("Moving on before the delay restarts it for the new icon")
    func sweepRestartsDelay() {
        var machine = Machine(openDelay: 0.25, grace: 0.15)
        _ = machine.dockHover("A", now: 0)
        _ = machine.dockHover("B", now: 0.2)
        do { let effect = machine.tick(now: 0.3); #expect(effect == .none) }
        do { let effect = machine.tick(now: 0.46); #expect(effect == .show("B")) }
    }

    @Test("Leaving the Dock before the delay cancels the open")
    func leaveBeforeOpen() {
        var machine = Machine(openDelay: 0.25, grace: 0.15)
        _ = machine.dockHover("A", now: 0)
        _ = machine.dockHover(nil, now: 0.1)
        #expect(machine.phase == .idle)
        do { let effect = machine.tick(now: 1); #expect(effect == .none) }
    }

    @Test("Once open, the next icon switches with no delay")
    func switchIsInstant() {
        var machine = Machine(openDelay: 0.5, grace: 0.15)
        _ = machine.dockHover("A", now: 0)
        _ = machine.tick(now: 0.5)
        do { let effect = machine.dockHover("B", now: 0.6); #expect(effect == .show("B")) }
        // Even from the grace period after leaving A's icon.
        _ = machine.dockHover(nil, now: 0.7)
        do { let effect = machine.dockHover("C", now: 0.75); #expect(effect == .show("C")) }
    }

    @Test("Leaving the icon closes after the grace period")
    func graceThenHide() {
        var machine = Machine(openDelay: 0, grace: 0.15)
        _ = machine.dockHover("A", now: 0)
        _ = machine.dockHover(nil, now: 1)
        do { let effect = machine.tick(now: 1.1); #expect(effect == .none) }
        do { let effect = machine.tick(now: 1.16); #expect(effect == .hide) }
        #expect(machine.phase == .idle)
    }

    @Test("Reaching the panel within the grace period keeps it open")
    func reachPanel() {
        var machine = Machine(openDelay: 0, grace: 0.15)
        _ = machine.dockHover("A", now: 0)
        _ = machine.dockHover(nil, now: 1)
        _ = machine.pointer(inPanel: true, now: 1.1)
        do { let effect = machine.tick(now: 5); #expect(effect == .none) }
        #expect(machine.phase == .showing("A"))
        // Leaving the panel starts the grace period again.
        _ = machine.pointer(inPanel: false, now: 6)
        do { let effect = machine.tick(now: 6.2); #expect(effect == .hide) }
    }

    @Test("Coming back to the same icon cancels the close")
    func backToIcon() {
        var machine = Machine(openDelay: 0, grace: 0.15)
        _ = machine.dockHover("A", now: 0)
        _ = machine.dockHover(nil, now: 1)
        do { let effect = machine.dockHover("A", now: 1.05); #expect(effect == .none) }
        do { let effect = machine.tick(now: 2); #expect(effect == .none) }
        #expect(machine.phase == .showing("A"))
    }

    @Test("Pointer outside the panel but still on the icon keeps it open")
    func onIconOutsidePanel() {
        var machine = Machine(openDelay: 0, grace: 0.15)
        _ = machine.dockHover("A", now: 0)
        _ = machine.pointer(inPanel: false, now: 0.5)
        do { let effect = machine.tick(now: 3); #expect(effect == .none) }
    }

    @Test("After a dismissal the same icon doesn't reopen until the pointer moves on")
    func dismissSuppresses() {
        var machine = Machine(openDelay: 0, grace: 0.15)
        _ = machine.dockHover("A", now: 0)
        do { let effect = machine.dismiss(); #expect(effect == .hide) }
        do { let effect = machine.dismiss(); #expect(effect == .none) }
        do { let effect = machine.dockHover("A", now: 0.1); #expect(effect == .none) }
        do { let effect = machine.dockHover("B", now: 0.2); #expect(effect == .show("B")) }
        _ = machine.dismiss()
        _ = machine.dockHover(nil, now: 0.3)
        do { let effect = machine.dockHover("B", now: 0.4); #expect(effect == .show("B")) }
    }

    @Test("Negative settings are treated as zero")
    func clampsSettings() {
        let machine = Machine(openDelay: -1, grace: -1)
        #expect(machine.openDelay == 0)
        #expect(machine.grace == 0)
    }
}
