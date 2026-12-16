import CoreGraphics
import Testing

private struct FakeWindow: WindowOrderable, Equatable {
    let name: String
    var isMinimized = false
    var stackOrder: Int?
    var discoveryIndex: Int
}

@Suite("Window order")
struct WindowOrderingTests {
    @Test("Open windows front to back, minimized ones last")
    func minimizedLast() {
        let windows = [
            FakeWindow(name: "min A", isMinimized: true, stackOrder: 1, discoveryIndex: 0),
            FakeWindow(name: "back", stackOrder: 9, discoveryIndex: 1),
            FakeWindow(name: "front", stackOrder: 2, discoveryIndex: 2),
            FakeWindow(name: "min B", isMinimized: true, stackOrder: 0, discoveryIndex: 3),
        ]
        #expect(WindowOrdering.sorted(windows).map(\.name) == ["front", "back", "min B", "min A"])
    }

    @Test("Unknown stacking goes after known, in the app's own order")
    func unknownStacking() {
        let windows = [
            FakeWindow(name: "u2", stackOrder: nil, discoveryIndex: 5),
            FakeWindow(name: "known", stackOrder: 40, discoveryIndex: 9),
            FakeWindow(name: "u1", stackOrder: nil, discoveryIndex: 1),
        ]
        #expect(WindowOrdering.sorted(windows).map(\.name) == ["known", "u1", "u2"])
    }

    @Test func emptyAndSingle() {
        #expect(WindowOrdering.sorted([FakeWindow]()).isEmpty)
        let one = [FakeWindow(name: "solo", isMinimized: true, discoveryIndex: 0)]
        #expect(WindowOrdering.sorted(one) == one)
    }
}

@Suite("Pairing Accessibility windows with window numbers")
struct WindowMatcherTests {
    @Test func directLookupWins() {
        let ax = [AccessibilityWindowFacts(index: 0, title: "Doc", frame: CGRect(x: 0, y: 0, width: 800, height: 600), knownID: 77)]
        let listed = [ListedWindowFacts(id: 12, title: "Doc", frame: CGRect(x: 0, y: 0, width: 800, height: 600), layer: 0)]
        #expect(WindowMatcher.match(ax, with: listed) == [0: 77])
    }

    @Test("Same frame matches; the title breaks a tie")
    func frameThenTitle() {
        let frame = CGRect(x: 100, y: 100, width: 800, height: 600)
        let ax = [AccessibilityWindowFacts(index: 0, title: "Second", frame: frame, knownID: nil),
                  AccessibilityWindowFacts(index: 1, title: "First", frame: frame, knownID: nil)]
        let listed = [ListedWindowFacts(id: 1, title: "First", frame: frame, layer: 0),
                      ListedWindowFacts(id: 2, title: "Second", frame: frame.offsetBy(dx: 1, dy: 1), layer: 0)]
        #expect(WindowMatcher.match(ax, with: listed) == [0: 2, 1: 1])
    }

    @Test("Other layers and different frames don't match, and no number is used twice")
    func noFalseMatches() {
        let frame = CGRect(x: 0, y: 0, width: 400, height: 300)
        let ax = [AccessibilityWindowFacts(index: 0, title: "A", frame: frame, knownID: nil),
                  AccessibilityWindowFacts(index: 1, title: "B", frame: frame, knownID: nil),
                  AccessibilityWindowFacts(index: 2, title: "C", frame: CGRect(x: 500, y: 0, width: 10, height: 10), knownID: nil)]
        let listed = [ListedWindowFacts(id: 5, title: nil, frame: frame, layer: 0),
                      ListedWindowFacts(id: 6, title: nil, frame: frame, layer: 3)]
        #expect(WindowMatcher.match(ax, with: listed) == [0: 5])
    }
}
