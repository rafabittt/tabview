import CoreGraphics

/// The three thumbnail sizes offered in Settings.
enum ThumbnailSize: String, CaseIterable, Identifiable, Sendable {
    case small, medium, large

    var id: String { rawValue }

    /// The box a thumbnail is fitted into, in points (16:10).
    var box: CGSize {
        switch self {
        case .small: CGSize(width: 168, height: 105)
        case .medium: CGSize(width: 224, height: 140)
        case .large: CGSize(width: 304, height: 190)
        }
    }

    var label: String {
        switch self {
        case .small: String(localized: "Small")
        case .medium: String(localized: "Medium")
        case .large: String(localized: "Large")
        }
    }
}

/// How the panel shows windows: picture cards, or a plain list of titles when there are no pictures
/// (Screen Recording not granted).
enum PanelStyle: Equatable, Sendable {
    case cards(ThumbnailSize)
    case list
}

/// Spacing shared by the layout maths and the SwiftUI views, so the two always agree.
enum PanelMetrics {
    static let padding: CGFloat = 14
    static let headerHeight: CGFloat = 24
    static let headerSpacing: CGFloat = 10
    static let itemSpacing: CGFloat = 12
    static let titleSpacing: CGFloat = 6
    static let titleHeight: CGFloat = 16
    static let rowHeight: CGFloat = 30
    static let rowSpacing: CGFloat = 2
    static let listWidth: CGFloat = 320
    static let cornerRadius: CGFloat = 18
    static let maxListRows = 12
    static let visibleItemRange = 3...12
}

/// The size of the panel for a given number of windows, and whether it needs to scroll.
struct PanelLayout: Equatable, Sendable {
    let size: CGSize
    let visibleCount: Int
    let scrolls: Bool
    let horizontal: Bool

    /// - Parameters:
    ///   - count: number of windows to show.
    ///   - maxVisible: the user's cap on items shown before scrolling.
    ///   - available: room on the screen (visible frame minus margins).
    /// - Returns: `nil` when there is nothing to show.
    static func make(count: Int, style: PanelStyle, edge: DockEdge, maxVisible: Int, available: CGSize) -> PanelLayout? {
        guard count > 0 else { return nil }
        let p = PanelMetrics.self
        let chrome = p.padding * 2 + p.headerHeight + p.headerSpacing

        switch style {
        case .list:
            let cap = min(PanelMetrics.maxListRows, max(maxVisible, 1) * 2)
            let fit = fitting(room: available.height - chrome, item: p.rowHeight, spacing: p.rowSpacing)
            let visible = min(count, cap, fit)
            let height = chrome + extent(visible, item: p.rowHeight, spacing: p.rowSpacing)
            let width = min(p.listWidth, max(available.width, 0))
            return PanelLayout(size: CGSize(width: width, height: height), visibleCount: visible,
                               scrolls: visible < count, horizontal: false)

        case .cards(let thumbnail):
            let card = CGSize(width: thumbnail.box.width,
                              height: thumbnail.box.height + p.titleSpacing + p.titleHeight)
            let cap = min(max(maxVisible, 1), p.visibleItemRange.upperBound)
            if edge.runsHorizontally {
                let fit = fitting(room: available.width - p.padding * 2, item: card.width, spacing: p.itemSpacing)
                let visible = min(count, cap, fit)
                let width = p.padding * 2 + extent(visible, item: card.width, spacing: p.itemSpacing)
                return PanelLayout(size: CGSize(width: width, height: chrome + card.height),
                                   visibleCount: visible, scrolls: visible < count, horizontal: true)
            } else {
                let fit = fitting(room: available.height - chrome, item: card.height, spacing: p.itemSpacing)
                let visible = min(count, cap, fit)
                let height = chrome + extent(visible, item: card.height, spacing: p.itemSpacing)
                return PanelLayout(size: CGSize(width: p.padding * 2 + card.width, height: height),
                                   visibleCount: visible, scrolls: visible < count, horizontal: false)
            }
        }
    }

    /// How many items fit in `room`; never less than one.
    static func fitting(room: CGFloat, item: CGFloat, spacing: CGFloat) -> Int {
        guard item > 0 else { return 1 }
        return max(1, Int(((room + spacing) / (item + spacing)).rounded(.down)))
    }

    static func extent(_ count: Int, item: CGFloat, spacing: CGFloat) -> CGFloat {
        guard count > 0 else { return 0 }
        return CGFloat(count) * item + CGFloat(count - 1) * spacing
    }
}
