import CoreGraphics
import Testing

@Suite("Panel size and scrolling")
struct PanelLayoutTests {
    let roomy = CGSize(width: 1400, height: 780)
    let m = PanelMetrics.self

    @Test func nothingToShowMeansNoPanel() {
        #expect(PanelLayout.make(count: 0, style: .cards(.medium), edge: .bottom, maxVisible: 6, available: roomy) == nil)
    }

    @Test func aFewCardsInARowForABottomDock() throws {
        let layout = try #require(PanelLayout.make(count: 3, style: .cards(.medium), edge: .bottom, maxVisible: 6, available: roomy))
        let box = ThumbnailSize.medium.box
        #expect(layout.horizontal)
        #expect(!layout.scrolls)
        #expect(layout.visibleCount == 3)
        #expect(layout.size.width == m.padding * 2 + box.width * 3 + m.itemSpacing * 2)
        #expect(layout.size.height == m.padding * 2 + m.headerHeight + m.headerSpacing + box.height + m.titleSpacing + m.titleHeight)
    }

    @Test("Many windows are capped and scroll")
    func capAndScroll() throws {
        let layout = try #require(PanelLayout.make(count: 30, style: .cards(.small), edge: .bottom, maxVisible: 5, available: roomy))
        #expect(layout.visibleCount == 5)
        #expect(layout.scrolls)
    }

    @Test("The screen width also caps a row")
    func screenCapsRow() throws {
        let narrow = CGSize(width: 700, height: 600)
        let layout = try #require(PanelLayout.make(count: 10, style: .cards(.large), edge: .bottom, maxVisible: 12, available: narrow))
        #expect(layout.visibleCount == 2)
        #expect(layout.size.width <= narrow.width)
        #expect(layout.scrolls)
    }

    @Test func sideDocksStackCardsInAColumn() throws {
        let layout = try #require(PanelLayout.make(count: 8, style: .cards(.medium), edge: .left, maxVisible: 12,
                                                   available: CGSize(width: 1300, height: 860)))
        #expect(!layout.horizontal)
        #expect(layout.size.width == ThumbnailSize.medium.box.width + m.padding * 2)
        #expect(layout.size.height <= 860)
        #expect(layout.visibleCount == 4)
        #expect(layout.scrolls)
    }

    @Test func titleListWhenThereAreNoPictures() throws {
        let layout = try #require(PanelLayout.make(count: 4, style: .list, edge: .bottom, maxVisible: 6, available: roomy))
        #expect(!layout.horizontal)
        #expect(layout.size.width == m.listWidth)
        #expect(layout.size.height == m.padding * 2 + m.headerHeight + m.headerSpacing + m.rowHeight * 4 + m.rowSpacing * 3)
        let long = try #require(PanelLayout.make(count: 40, style: .list, edge: .bottom, maxVisible: 6, available: roomy))
        #expect(long.visibleCount == m.maxListRows)
        #expect(long.scrolls)
    }

    @Test("At least one item always shows, even with no room")
    func neverZero() throws {
        let layout = try #require(PanelLayout.make(count: 3, style: .cards(.large), edge: .bottom, maxVisible: 6,
                                                   available: CGSize(width: 50, height: 50)))
        #expect(layout.visibleCount == 1)
    }

    @Test(arguments: ThumbnailSize.allCases)
    func thumbnailBoxesAre16by10(size: ThumbnailSize) {
        #expect(abs(size.box.width / size.box.height - 1.6) < 0.001)
    }
}
