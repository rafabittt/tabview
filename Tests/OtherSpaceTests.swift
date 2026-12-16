import CoreGraphics
import Foundation
import Testing

@Suite("Windows on other desktops")
struct OtherSpaceTests {
    private let minimum = CGSize(width: 60, height: 40)

    private func window(_ id: UInt32, layer: Int = 0, width: CGFloat = 800, height: CGFloat = 600) -> ListedWindowFacts {
        ListedWindowFacts(id: id, title: nil, frame: CGRect(x: 0, y: 0, width: width, height: height), layer: layer)
    }

    @Test("Off-screen normal windows that Accessibility missed are searched for")
    func offScreenMissed() {
        let listed = [window(1), window(2), window(3)]
        let missing = OtherSpaceRules.missing(listed: listed, onScreen: [1], seen: [1, 3], minimumSize: minimum)
        #expect(missing == [2])
    }

    @Test("Menus, panels and tiny helper windows are left out")
    func skipsNonWindows() {
        let listed = [window(1, layer: 25), window(2, width: 10, height: 10), window(3, width: 300, height: 20)]
        let missing = OtherSpaceRules.missing(listed: listed, onScreen: [], seen: [], minimumSize: minimum)
        #expect(missing.isEmpty)
    }

    @Test("Nothing is searched for when every window is already known")
    func nothingMissing() {
        let listed = [window(1), window(2)]
        #expect(OtherSpaceRules.missing(listed: listed, onScreen: [1], seen: [2], minimumSize: minimum).isEmpty)
    }

    @Test("Remote token: process id, zero, marker, element number, little-endian")
    func tokenLayout() {
        let token = OtherSpaceRules.token(pid: 0x0102_0304, elementID: 0x0A0B)
        #expect(token.count == 20)
        #expect(Array(token) == [0x04, 0x03, 0x02, 0x01, 0, 0, 0, 0, 0x6F, 0x63, 0x6F, 0x63,
                                 0x0B, 0x0A, 0, 0, 0, 0, 0, 0])
    }

    @Test("Windows on other desktops sort with the rest by stacking order")
    func otherSpaceOrder() {
        struct W: WindowOrderable { let isMinimized: Bool; let stackOrder: Int?; let discoveryIndex: Int }
        let sorted = WindowOrdering.sorted([W(isMinimized: false, stackOrder: 5, discoveryIndex: 0),
                                            W(isMinimized: false, stackOrder: 2, discoveryIndex: 1)])
        #expect(sorted.map(\.discoveryIndex) == [1, 0])
    }
}
