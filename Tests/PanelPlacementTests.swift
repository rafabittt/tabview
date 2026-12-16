import CoreGraphics
import Testing

@Suite("Where the panel goes")
struct PanelPlacementTests {
    // A 1440×900 main screen with a 25 pt menu bar and a bottom Dock 70 pt tall.
    let main = CGRect(x: 0, y: 0, width: 1440, height: 900)
    let mainVisible = CGRect(x: 0, y: 70, width: 1440, height: 805)
    let size = CGSize(width: 500, height: 200)

    @Test func bottomDockCentresAboveTheIcon() {
        let icon = CGRect(x: 700, y: 6, width: 56, height: 56)
        let origin = PanelPlacement.origin(panelSize: size, iconRect: icon, edge: .bottom, visibleFrame: mainVisible, gap: 10, margin: 8)
        #expect(origin == CGPoint(x: 728 - 250, y: 72))
    }

    @Test func bottomDockClampsToTheLeftAndRightEdges() {
        let left = CGRect(x: 4, y: 6, width: 56, height: 56)
        let right = CGRect(x: 1380, y: 6, width: 56, height: 56)
        let atLeft = PanelPlacement.origin(panelSize: size, iconRect: left, edge: .bottom, visibleFrame: mainVisible, gap: 10, margin: 8)
        let atRight = PanelPlacement.origin(panelSize: size, iconRect: right, edge: .bottom, visibleFrame: mainVisible, gap: 10, margin: 8)
        #expect(atLeft.x == 8)
        #expect(atRight.x == CGFloat(1440 - 8 - 500))
    }

    @Test func leftDockOpensToTheRight() {
        let visible = CGRect(x: 70, y: 0, width: 1370, height: 875)
        let icon = CGRect(x: 6, y: 400, width: 56, height: 56)
        let origin = PanelPlacement.origin(panelSize: size, iconRect: icon, edge: .left, visibleFrame: visible, gap: 10, margin: 8)
        #expect(origin == CGPoint(x: 72, y: 428 - 100))
    }

    @Test func rightDockOpensToTheLeft() {
        let visible = CGRect(x: 0, y: 0, width: 1370, height: 875)
        let icon = CGRect(x: 1378, y: 400, width: 56, height: 56)
        let origin = PanelPlacement.origin(panelSize: size, iconRect: icon, edge: .right, visibleFrame: visible, gap: 10, margin: 8)
        #expect(origin == CGPoint(x: 1378 - 10 - 500, y: 328))
    }

    @Test("Side Docks keep the panel inside the screen top and bottom")
    func sideDockClampsVertically() {
        let visible = CGRect(x: 70, y: 0, width: 1370, height: 875)
        let nearTop = CGRect(x: 6, y: 840, width: 56, height: 56)
        let nearBottom = CGRect(x: 6, y: 2, width: 56, height: 56)
        let top = PanelPlacement.origin(panelSize: size, iconRect: nearTop, edge: .left, visibleFrame: visible, gap: 10, margin: 8)
        let bottom = PanelPlacement.origin(panelSize: size, iconRect: nearBottom, edge: .left, visibleFrame: visible, gap: 10, margin: 8)
        #expect(top.y == CGFloat(875 - 8 - 200))
        #expect(bottom.y == 8)
        let right = PanelPlacement.origin(panelSize: size, iconRect: CGRect(x: 1378, y: 840, width: 56, height: 56), edge: .right,
                                          visibleFrame: CGRect(x: 0, y: 0, width: 1370, height: 875), gap: 10, margin: 8)
        #expect(right.y == CGFloat(875 - 8 - 200))
    }

    @Test("A panel wider than the screen keeps its leading edge visible")
    func oversizedPanel() {
        let wide = CGSize(width: 2000, height: 200)
        let origin = PanelPlacement.origin(panelSize: wide, iconRect: CGRect(x: 700, y: 6, width: 56, height: 56), edge: .bottom,
                                           visibleFrame: mainVisible, gap: 10, margin: 8)
        #expect(origin.x == 8)
    }

    @Test("The panel follows the Dock to a second display, even one with a different origin")
    func secondDisplay() {
        // A 1920×1080 display to the left of the main one and a bit lower.
        let external = CGRect(x: -1920, y: -180, width: 1920, height: 1080)
        let screens = [main, external]
        let icon = CGRect(x: -1000, y: -174, width: 64, height: 64)
        #expect(PanelPlacement.screenIndex(for: icon, screens: screens) == 1)
        let visible = CGRect(x: -1920, y: -100, width: 1920, height: 1000)
        let origin = PanelPlacement.origin(panelSize: size, iconRect: icon, edge: .bottom, visibleFrame: visible, gap: 10, margin: 8)
        #expect(origin == CGPoint(x: -968 - 250, y: -174 + 64 + 10))
        let nearLeft = PanelPlacement.origin(panelSize: size, iconRect: CGRect(x: -1915, y: -174, width: 64, height: 64), edge: .bottom,
                                             visibleFrame: visible, gap: 10, margin: 8)
        #expect(nearLeft.x == CGFloat(-1920 + 8))
    }

    @Test func screenIndexPrefersTheLargestOverlapThenTheNearest() {
        let screens = [main, CGRect(x: 1440, y: 0, width: 1280, height: 800)]
        let straddling = CGRect(x: 1420, y: 10, width: 60, height: 60)   // 20 pt on main, 40 pt on the second
        #expect(PanelPlacement.screenIndex(for: straddling, screens: screens) == 1)
        let offscreen = CGRect(x: 3000, y: 10, width: 10, height: 10)
        #expect(PanelPlacement.screenIndex(for: offscreen, screens: screens) == 1)
        #expect(PanelPlacement.screenIndex(for: offscreen, screens: []) == nil)
    }

    @Test func dockEdgeFromTheDockListShape() {
        let icon = CGRect(x: 700, y: 6, width: 56, height: 56)
        #expect(PanelPlacement.dockEdge(dockFrame: CGRect(x: 300, y: 0, width: 800, height: 70), iconRect: icon,
                                        screenFrame: main, preference: "left") == .bottom)
        #expect(PanelPlacement.dockEdge(dockFrame: CGRect(x: 0, y: 200, width: 70, height: 500), iconRect: icon,
                                        screenFrame: main, preference: nil) == .left)
        #expect(PanelPlacement.dockEdge(dockFrame: CGRect(x: 1370, y: 200, width: 70, height: 500), iconRect: icon,
                                        screenFrame: main, preference: nil) == .right)
    }

    @Test func dockEdgeFallsBackToPreferenceThenGeometry() {
        let icon = CGRect(x: 1380, y: 400, width: 56, height: 56)
        #expect(PanelPlacement.dockEdge(dockFrame: nil, iconRect: icon, screenFrame: main, preference: "left") == .left)
        #expect(PanelPlacement.dockEdge(dockFrame: nil, iconRect: icon, screenFrame: main, preference: nil) == .right)
        #expect(PanelPlacement.dockEdge(dockFrame: .zero, iconRect: CGRect(x: 4, y: 400, width: 56, height: 56),
                                        screenFrame: main, preference: "garbage") == .left)
        #expect(PanelPlacement.dockEdge(dockFrame: nil, iconRect: CGRect(x: 700, y: 4, width: 56, height: 56),
                                        screenFrame: main, preference: nil) == .bottom)
    }

    @Test func accessibilityCoordinatesFlipAroundThePrimaryScreen() {
        let ax = CGRect(x: 700, y: 838, width: 56, height: 56)   // near the bottom, measured from the top
        #expect(ScreenCoordinates.appKitRect(fromAccessibility: ax, primaryScreenHeight: 900) == CGRect(x: 700, y: 6, width: 56, height: 56))
        // A display above the main one has negative Accessibility y.
        let above = CGRect(x: 100, y: -500, width: 50, height: 50)
        #expect(ScreenCoordinates.appKitRect(fromAccessibility: above, primaryScreenHeight: 900).minY == 1350)
    }

    @Test("Travelling from the icon to the panel keeps it open")
    func corridorKeepsPanelOpen() {
        let icon = CGRect(x: 700, y: 6, width: 56, height: 56)
        let panel = CGRect(x: 478, y: 72, width: 500, height: 200)
        #expect(PanelPlacement.keepsPanelOpen(pointer: CGPoint(x: 728, y: 66), iconRect: icon, panelFrame: panel, edge: .bottom))
        #expect(PanelPlacement.keepsPanelOpen(pointer: CGPoint(x: 900, y: 150), iconRect: icon, panelFrame: panel, edge: .bottom))
        #expect(!PanelPlacement.keepsPanelOpen(pointer: CGPoint(x: 1000, y: 66), iconRect: icon, panelFrame: panel, edge: .bottom))
        #expect(!PanelPlacement.keepsPanelOpen(pointer: CGPoint(x: 728, y: 400), iconRect: icon, panelFrame: panel, edge: .bottom))

        let leftIcon = CGRect(x: 6, y: 400, width: 56, height: 56)
        let leftPanel = CGRect(x: 72, y: 328, width: 500, height: 200)
        #expect(PanelPlacement.keepsPanelOpen(pointer: CGPoint(x: 66, y: 428), iconRect: leftIcon, panelFrame: leftPanel, edge: .left))
        let rightIcon = CGRect(x: 1378, y: 400, width: 56, height: 56)
        let rightPanel = CGRect(x: 868, y: 328, width: 500, height: 200)
        #expect(PanelPlacement.keepsPanelOpen(pointer: CGPoint(x: 1372, y: 428), iconRect: rightIcon, panelFrame: rightPanel, edge: .right))
        #expect(!PanelPlacement.keepsPanelOpen(pointer: CGPoint(x: 1372, y: 600), iconRect: rightIcon, panelFrame: rightPanel, edge: .right))
    }
}
