import SwiftUI

struct ContentsItem: Identifiable {
    let id = UUID()
    let title: String
    let depth: Int
    let isCurrent: Bool
    let action: () -> Void
}

struct BookmarkItem: Identifiable {
    let id = UUID()
    let label: String
    let action: () -> Void
    let delete: () -> Void
}

struct HighlightItem: Identifiable {
    let id = UUID()
    let color: Color
    let styleIcon: String
    let snippet: String
    let note: String?
    let action: () -> Void
    let delete: () -> Void
}

struct ContentsDrawerLayer: View {
    @Environment(\.theme) private var theme
    let bookTitle: String
    let items: [ContentsItem]
    let isLoaded: Bool
    let bookmarks: [BookmarkItem]
    var highlights: [HighlightItem] = []
    var exportText: String = ""
    var onClose: () -> Void

    @State private var tab: Tab = .headings

    private enum Tab: String, CaseIterable, Identifiable {
        case headings = "Headings"
        case bookmarks = "Bookmarks"
        case highlights = "Highlights"
        var id: String { rawValue }
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Color.black.opacity(0.35)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onClose)
                    .transition(.opacity)
                    .accessibilityHidden(true)

                drawer
                    .frame(width: min(340, proxy.size.width * 0.86))
                    .frame(maxHeight: .infinity)
                    .background {
                        GlassDrawerBackground(tint: theme.panelSurface)
                    }
                    .gesture(
                        DragGesture().onEnded { value in
                            if value.translation.width < -60 { onClose() }
                        }
                    )
                    .transition(.move(edge: .leading))
                    .accessibilityAddTraits(.isModal)
            }
        }
    }

    private var drawer: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Navigation")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(theme.textPrimary)
                    Text(bookTitle)
                        .font(.system(size: 12))
                        .lineLimit(1)
                        .foregroundStyle(theme.textSecondary)
                }
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(theme.icon)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Close navigation")
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)

            HStack(spacing: 22) {
                ForEach(Tab.allCases) { option in
                    Button { tab = option } label: {
                        VStack(spacing: 6) {
                            Text(option.rawValue)
                                .font(.system(size: 14, weight: tab == option ? .semibold : .regular))
                                .foregroundStyle(tab == option ? theme.textPrimary : theme.textSecondary)
                            Rectangle()
                                .fill(tab == option ? theme.accent : Color.clear)
                                .frame(height: 2)
                        }
                        .frame(minHeight: 44, alignment: .bottom)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(tab == option ? .isSelected : [])
                }
                Spacer()
            }
            .padding(.horizontal, 18)

            Rectangle().fill(theme.separator).frame(height: 1)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    switch tab {
                    case .headings: headingRows
                    case .bookmarks: bookmarkRows
                    case .highlights: highlightRows
                    }
                }
                .padding(.vertical, 8)
            }
        }
        .padding(.top, 4)
    }

    @ViewBuilder
    private var headingRows: some View {
        if !isLoaded {
            ProgressView().padding(18)
        } else if items.isEmpty {
            Text("This book has no table of contents.")
                .font(.system(size: 14))
                .foregroundStyle(theme.textSecondary)
                .padding(18)
        } else {
            ForEach(items) { item in
                Button(action: item.action) {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: item.depth == 0 ? "chevron.down" : "chevron.right")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(theme.textSecondary)
                            .frame(width: 12, height: 20)
                            .opacity(0.8)
                        Text(item.title)
                            .font(font(for: item.depth))
                            .foregroundStyle(item.depth >= 2 ? theme.textSecondary : theme.textPrimary)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .padding(.leading, 18 + CGFloat(min(item.depth, 4)) * 18)
                    .padding(.trailing, 18)
                    .padding(.vertical, item.depth == 0 ? 11 : 8)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .background(item.isCurrent ? theme.accent.opacity(0.16) : Color.clear)
                    .overlay(alignment: .leading) {
                        Rectangle()
                            .fill(item.isCurrent ? theme.accent : Color.clear)
                            .frame(width: 4)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(item.isCurrent ? .isSelected : [])
            }
        }
    }

    @ViewBuilder
    private var bookmarkRows: some View {
        if bookmarks.isEmpty {
            Text("No bookmarks yet. Tap the bookmark button while reading.")
                .font(.system(size: 14))
                .foregroundStyle(theme.textSecondary)
                .padding(18)
        } else {
            ForEach(bookmarks) { item in
                HStack {
                    Button(action: item.action) {
                        HStack(spacing: 10) {
                            Image(systemName: "bookmark.fill").foregroundStyle(theme.accent)
                            Text(item.label)
                                .font(.system(size: 15))
                                .foregroundStyle(theme.textPrimary)
                            Spacer(minLength: 0)
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Button(action: item.delete) {
                        Image(systemName: "trash")
                            .foregroundStyle(theme.textSecondary)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Delete bookmark")
                }
                .padding(.horizontal, 18)
            }
        }
    }

    @ViewBuilder
    private var highlightRows: some View {
        if highlights.isEmpty {
            Text("No highlights yet. Select text while reading to highlight it or add a note.")
                .font(.system(size: 14))
                .foregroundStyle(theme.textSecondary)
                .padding(18)
        } else {
            ShareLink(item: exportText, subject: Text("Highlights from \(bookTitle)")) {
                Label("Export as Markdown", systemImage: "square.and.arrow.up")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(theme.accent)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(.horizontal, 18)
            }
            ForEach(highlights) { item in
                HStack(alignment: .top, spacing: 0) {
                    Button(action: item.action) {
                        HStack(alignment: .top, spacing: 10) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(item.color)
                                .frame(width: 4)
                                .padding(.vertical, 2)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.snippet)
                                    .font(.system(size: 14))
                                    .foregroundStyle(theme.textPrimary)
                                    .lineLimit(4)
                                    .multilineTextAlignment(.leading)
                                if let note = item.note, !note.isEmpty {
                                    Label(note, systemImage: "note.text")
                                        .font(.system(size: 12))
                                        .foregroundStyle(theme.textSecondary)
                                        .lineLimit(3)
                                        .multilineTextAlignment(.leading)
                                }
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 8)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Button(action: item.delete) {
                        Image(systemName: "trash")
                            .foregroundStyle(theme.textSecondary)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Delete highlight")
                }
                .padding(.leading, 18)
                .padding(.trailing, 6)
                Rectangle().fill(theme.separator).frame(height: 1).padding(.leading, 18)
            }
        }
    }

    private func font(for depth: Int) -> Font {
        switch depth {
        case 0: return .system(size: 16, weight: .bold)
        case 1: return .system(size: 15, weight: .semibold)
        case 2: return .system(size: 14, weight: .medium)
        default: return .system(size: 13)
        }
    }
}

private struct GlassDrawerBackground: View {
    let tint: Color

    var body: some View {
        Rectangle()
            .fill(.ultraThinMaterial)
            .overlay(tint.opacity(0.88))
            .overlay(alignment: .trailing) {
                Rectangle().fill(Color.white.opacity(0.2)).frame(width: 0.6)
            }
            .shadow(color: .black.opacity(0.3), radius: 16, x: 4, y: 0)
            .ignoresSafeArea()
    }
}
