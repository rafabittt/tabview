import SwiftUI

/// The panel's content: the app header, then the windows as cards (or as a title list
/// when there are no pictures).
struct PreviewContent: View {
    @ObservedObject var model: PreviewModel
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let layout = model.layout
        VStack(alignment: .leading, spacing: PanelMetrics.headerSpacing) {
            header
            ScrollViewReader { proxy in
                ScrollView(layout?.horizontal == true ? .horizontal : .vertical, showsIndicators: layout?.scrolls == true) {
                    items
                }
                .scrollDisabled(layout?.scrolls != true)
                .onChange(of: model.highlightedID) { _, id in
                    guard let id, model.hoveredID != id else { return }
                    withAnimation(.easeOut(duration: 0.15)) { proxy.scrollTo(id) }
                }
            }
        }
        .padding(PanelMetrics.padding)
        .frame(width: layout?.size.width, height: layout?.size.height, alignment: .topLeading)
        .background {
            if model.solidBackground {
                RoundedRectangle(cornerRadius: PanelMetrics.cornerRadius, style: .continuous)
                    .fill(Color(nsColor: .windowBackgroundColor))
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: PanelMetrics.cornerRadius, style: .continuous)
                .strokeBorder(contrast == .increased ? Color.primary.opacity(0.5) : Color(nsColor: .separatorColor),
                              lineWidth: contrast == .increased ? 1.5 : 0.5)
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(nsImage: model.appIcon)
                .resizable()
                .interpolation(.high)
                .frame(width: 20, height: 20)
                .accessibilityHidden(true)
            Text(model.appName)
                .font(.system(size: 13, weight: .semibold))
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 8)
            Text(TitleText.windowCount(total: model.windows.count, minimized: model.minimizedCount))
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(height: PanelMetrics.headerHeight)
        .padding(.horizontal, 2)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var items: some View {
        switch model.style {
        case .cards(let size):
            let cards = ForEach(model.windows) { entry in
                WindowCard(entry: entry, image: model.images[entry.id], appIcon: model.appIcon, size: size,
                           isHighlighted: model.highlightedID == entry.id, showsControls: model.hoveredID == entry.id,
                           model: model)
                    .id(entry.id)
            }
            if model.layout?.horizontal == true {
                LazyHStack(alignment: .top, spacing: PanelMetrics.itemSpacing) { cards }
            } else {
                LazyVStack(alignment: .leading, spacing: PanelMetrics.itemSpacing) { cards }
            }
        case .list:
            LazyVStack(alignment: .leading, spacing: PanelMetrics.rowSpacing) {
                ForEach(model.windows) { entry in
                    WindowRow(entry: entry, appIcon: model.appIcon, isHighlighted: model.highlightedID == entry.id,
                              showsControls: model.hoveredID == entry.id, model: model)
                        .id(entry.id)
                }
            }
        }
    }
}
