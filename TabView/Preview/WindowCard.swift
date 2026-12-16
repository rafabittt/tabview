import SwiftUI

/// One window as a rounded card: its picture, then its title.
struct WindowCard: View {
    let entry: WindowEntry
    let image: CGImage?
    let appIcon: NSImage
    let size: ThumbnailSize
    let isHighlighted: Bool
    let showsControls: Bool
    let model: PreviewModel

    @Environment(\.colorSchemeContrast) private var contrast

    private let radius: CGFloat = 11

    var body: some View {
        let box = size.box
        VStack(spacing: PanelMetrics.titleSpacing) {
            ZStack {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Color.primary.opacity(isHighlighted ? 0.09 : 0.05))
                picture
                    .opacity(entry.isMinimized ? 0.45 : 1)
                    .saturation(entry.isMinimized ? 0.4 : 1)
            }
            .frame(width: box.width, height: box.height)
            .overlay(alignment: .bottomLeading) {
                if entry.isMinimized { MinimizedBadge().padding(8) } else if entry.isOnOtherSpace { OtherDesktopBadge().padding(8) }
            }
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(ringColor, lineWidth: isHighlighted ? 2.5 : 1)
            }
            .overlay(alignment: .topTrailing) {
                if showsControls { WindowControls(entry: entry, model: model).padding(7) }
            }

            Text(TitleText.middleTruncated(entry.title, maxLength: 160))
                .font(.system(size: 11.5, weight: isHighlighted ? .medium : .regular))
                .foregroundStyle(isHighlighted ? .primary : .secondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(width: box.width, height: PanelMetrics.titleHeight)
                .help(entry.title)
        }
        .contentShape(Rectangle())
        .onTapGesture { model.onChoose(entry) }
        .background(HoverTracker { inside in
            inside ? model.mouseEntered(entry.id) : model.mouseExited(entry.id)
        })
        .accessibilityElement(children: .contain)
        .accessibilityLabel(entry.isMinimized ? String(localized: "\(entry.title), minimized") : entry.title)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { model.onChoose(entry) }
    }

    private var ringColor: Color {
        if isHighlighted { return .accentColor }
        return contrast == .increased ? Color.primary.opacity(0.4) : Color.primary.opacity(0.08)
    }

    @ViewBuilder
    private var picture: some View {
        if let image {
            Image(decorative: image, scale: 1)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
                .padding(8)
        } else {
            Image(nsImage: appIcon)
                .resizable()
                .interpolation(.high)
                .frame(width: min(64, size.box.height * 0.5), height: min(64, size.box.height * 0.5))
                .opacity(0.85)
        }
    }
}

/// One window as a row (used when there are no pictures).
struct WindowRow: View {
    let entry: WindowEntry
    let appIcon: NSImage
    let isHighlighted: Bool
    let showsControls: Bool
    let model: PreviewModel

    var body: some View {
        HStack(spacing: 8) {
            Image(nsImage: appIcon)
                .resizable()
                .frame(width: 16, height: 16)
                .opacity(entry.isMinimized ? 0.5 : 1)
            Text(TitleText.middleTruncated(entry.title, maxLength: 160))
                .font(.system(size: 12.5))
                .foregroundStyle(entry.isMinimized ? .secondary : .primary)
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer(minLength: 4)
            if showsControls {
                WindowControls(entry: entry, model: model)
            } else if entry.isMinimized {
                MinimizedBadge(compact: true)
            } else if entry.isOnOtherSpace {
                OtherDesktopBadge(compact: true)
            }
        }
        .padding(.horizontal, 8)
        .frame(height: PanelMetrics.rowHeight)
        .background {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(isHighlighted ? Color.accentColor.opacity(0.16) : .clear)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(isHighlighted ? Color.accentColor : .clear, lineWidth: 1.5)
        }
        .contentShape(Rectangle())
        .onTapGesture { model.onChoose(entry) }
        .background(HoverTracker { inside in
            inside ? model.mouseEntered(entry.id) : model.mouseExited(entry.id)
        })
        .help(entry.title)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(entry.isMinimized ? String(localized: "\(entry.title), minimized") : entry.title)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { model.onChoose(entry) }
    }
}

/// The small "Minimized" label.
struct MinimizedBadge: View {
    var compact = false

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "arrow.down.right.and.arrow.up.left")
                .font(.system(size: 8, weight: .bold))
            if !compact { Text("Minimized") }
        }
        .font(.system(size: 10, weight: .medium))
        .foregroundStyle(.secondary)
        .padding(.horizontal, compact ? 5 : 7)
        .padding(.vertical, 3)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.1), lineWidth: 0.5))
        .accessibilityLabel("Minimized")
    }
}

/// Marks a window on another desktop or in full screen; its picture may be from the last
/// time it was on screen.
struct OtherDesktopBadge: View {
    var compact = false

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "rectangle.on.rectangle")
                .font(.system(size: 8, weight: .bold))
            if !compact { Text("Other Desktop") }
        }
        .font(.system(size: 10, weight: .medium))
        .foregroundStyle(.secondary)
        .padding(.horizontal, compact ? 5 : 7)
        .padding(.vertical, 3)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.1), lineWidth: 0.5))
        .accessibilityLabel("Other Desktop")
    }
}

/// Minimize and close, shown on the card under the mouse.
struct WindowControls: View {
    let entry: WindowEntry
    let model: PreviewModel

    var body: some View {
        HStack(spacing: 5) {
            if !entry.isMinimized {
                ControlButton(symbol: "minus", label: String(localized: "Minimize window")) { model.onMinimize(entry) }
            }
            ControlButton(symbol: "xmark", label: String(localized: "Close window")) { model.onClose(entry) }
        }
    }
}

private struct ControlButton: View {
    let symbol: String
    let label: String
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(hovering ? Color.primary : Color.secondary)
                .frame(width: 20, height: 20)
                .background(.regularMaterial, in: Circle())
                .overlay(Circle().strokeBorder(Color.primary.opacity(hovering ? 0.25 : 0.12), lineWidth: 0.5))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(label)
        .accessibilityLabel(label)
    }
}
