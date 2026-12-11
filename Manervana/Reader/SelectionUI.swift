import SwiftUI
import UIKit

struct SelectionContext: Equatable {
    var text: String
    var rect: CGRect
    var locator: String
    var existingID: UUID?
}

struct QuotePayload: Identifiable {
    let id = UUID()
    let text: String
}

struct DictionaryTerm: Identifiable {
    let id = UUID()
    let term: String
}

struct NoteTarget: Identifiable {
    let id = UUID()
    let highlight: Highlight
}

@MainActor
final class SelectionHub: ObservableObject {
    @Published var context: SelectionContext?
    @Published var quote: QuotePayload?
    @Published var dictionary: DictionaryTerm?
    @Published var noteTarget: NoteTarget?
}

struct SelectionUI: ViewModifier {
    @ObservedObject var hub: SelectionHub
    let book: Book
    var styles: [HighlightStyle] = HighlightStyle.allCases
    var apply: (HighlightStyle, HighlightColor) -> Highlight?
    var delete: () -> Void
    var dismiss: () -> Void

    @AppStorage("highlightStyle") private var styleRaw = HighlightStyle.highlight.rawValue
    @AppStorage("highlightColor") private var colorRaw = HighlightColor.olive.rawValue

    private var style: HighlightStyle {
        let stored = HighlightStyle(rawValue: styleRaw) ?? .highlight
        return styles.contains(stored) ? stored : (styles.first ?? .highlight)
    }
    private var color: HighlightColor { HighlightColor(rawValue: colorRaw) ?? .olive }

    private let menuWidth: CGFloat = 310
    private let menuHeight: CGFloat = 142

    func body(content: Content) -> some View {
        content
            .overlay { menuLayer }
            .background {
                ZStack {
                    Color.clear.sheet(item: $hub.quote) { payload in
                        QuoteCardSheet(text: payload.text, author: book.author, title: book.title)
                    }
                    Color.clear.sheet(item: $hub.dictionary) { item in
                        DictionaryView(term: item.term)
                    }
                    Color.clear.sheet(item: $hub.noteTarget) { target in
                        NoteSheet(highlight: target.highlight)
                    }
                }
            }
    }

    @ViewBuilder
    private var menuLayer: some View {
        GeometryReader { proxy in
            if let context = hub.context {
                SelectionMenuView(
                    styles: styles,
                    selectedStyle: style,
                    selectedColor: color,
                    canDelete: context.existingID != nil,
                    text: context.text,
                    onStyle: { newStyle in
                        styleRaw = newStyle.rawValue
                        _ = apply(newStyle, color)
                        dismiss()
                    },
                    onColor: { newColor in
                        colorRaw = newColor.rawValue
                        _ = apply(style, newColor)
                        dismiss()
                    },
                    onHighlight: {
                        _ = apply(style, color)
                        dismiss()
                    },
                    onNote: {
                        let created = apply(style, color)
                        dismiss()
                        if let created { hub.noteTarget = NoteTarget(highlight: created) }
                    },
                    onDelete: { delete() },
                    onCopy: {
                        UIPasteboard.general.string = context.text
                        dismiss()
                    },
                    onDictionary: {
                        let term = context.text.trimmingCharacters(in: .whitespacesAndNewlines)
                        dismiss()
                        hub.dictionary = DictionaryTerm(term: String(term.prefix(80)))
                    },
                    onShare: {
                        let text = context.text
                        dismiss()
                        hub.quote = QuotePayload(text: text)
                    }
                )
                .frame(width: menuWidth)
                .position(position(for: context.rect, in: proxy.size))
            }
        }
        .ignoresSafeArea()
    }

    private func position(for rect: CGRect, in size: CGSize) -> CGPoint {
        let x = min(max(rect.midX, menuWidth / 2 + 8), size.width - menuWidth / 2 - 8)
        var y = rect.maxY + 14 + menuHeight / 2
        if y + menuHeight / 2 > size.height - 24 {
            y = rect.minY - 14 - menuHeight / 2
        }
        y = max(y, menuHeight / 2 + 60)
        return CGPoint(x: x, y: y)
    }
}

extension View {
    func selectionUI(
        hub: SelectionHub,
        book: Book,
        styles: [HighlightStyle] = HighlightStyle.allCases,
        apply: @escaping (HighlightStyle, HighlightColor) -> Highlight?,
        delete: @escaping () -> Void,
        dismiss: @escaping () -> Void
    ) -> some View {
        modifier(SelectionUI(hub: hub, book: book, styles: styles, apply: apply, delete: delete, dismiss: dismiss))
    }
}

struct SelectionMenuView: View {
    let styles: [HighlightStyle]
    let selectedStyle: HighlightStyle
    let selectedColor: HighlightColor
    let canDelete: Bool
    let text: String
    var onStyle: (HighlightStyle) -> Void
    var onColor: (HighlightColor) -> Void
    var onHighlight: () -> Void
    var onNote: () -> Void
    var onDelete: () -> Void
    var onCopy: () -> Void
    var onDictionary: () -> Void
    var onShare: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                ForEach(styles) { style in
                    Button { onStyle(style) } label: {
                        Image(systemName: style.systemImage)
                            .font(.system(size: 19))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 36)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.white.opacity(selectedStyle == style ? 0.18 : 0))
                            )
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(style.name)
                    .accessibilityAddTraits(selectedStyle == style ? .isSelected : [])
                    Spacer(minLength: 0)
                }
                Button(action: onShare) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 19))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 36)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Share as quote card")
            }

            HStack {
                ForEach(HighlightColor.allCases) { color in
                    Button { onColor(color) } label: {
                        Capsule()
                            .fill(color.color)
                            .frame(width: 44, height: 24)
                            .overlay {
                                if selectedColor == color {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(.white)
                                }
                            }
                    }
                    .accessibilityLabel(color.name)
                    .accessibilityAddTraits(selectedColor == color ? .isSelected : [])
                    if color != HighlightColor.allCases.last { Spacer(minLength: 0) }
                }
            }

            Rectangle().fill(Color(hex: 0x4A4A4D)).frame(height: 1)

            HStack {
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 17))
                        .foregroundStyle(.white)
                        .opacity(canDelete ? 1 : 0.35)
                        .frame(width: 30, height: 30)
                        .contentShape(Rectangle())
                }
                .disabled(!canDelete)
                .accessibilityLabel("Delete highlight")
                Spacer(minLength: 0)
                textButton("Copy", action: onCopy)
                Spacer(minLength: 0)
                textButton("Highlight", action: onHighlight)
                Spacer(minLength: 0)
                textButton("Note", action: onNote)
                Spacer(minLength: 0)
                textButton("Dict.", action: onDictionary)
                Spacer(minLength: 0)
                Menu {
                    ShareLink("Share text", item: text)
                } label: {
                    Text("More")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(minHeight: 30)
                }
            }
        }
        .padding(.top, 12)
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
        .glassSurface(tint: Color(hex: 0x1F2024), opacity: 0.66, radius: 18)
    }

    private func textButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white)
                .frame(minHeight: 30)
                .contentShape(Rectangle())
        }
    }
}

struct DictionaryView: UIViewControllerRepresentable {
    let term: String

    func makeUIViewController(context: Context) -> UIReferenceLibraryViewController {
        UIReferenceLibraryViewController(term: term)
    }

    func updateUIViewController(_ uiViewController: UIReferenceLibraryViewController, context: Context) {}
}

struct NoteSheet: View {
    @Environment(\.dismiss) private var dismiss
    let highlight: Highlight
    @State private var text: String

    init(highlight: Highlight) {
        self.highlight = highlight
        _text = State(initialValue: highlight.note ?? "")
    }

    var body: some View {
        NavigationStack {
            TextEditor(text: $text)
                .padding()
                .navigationTitle("Note")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                            highlight.note = trimmed.isEmpty ? nil : trimmed
                            dismiss()
                        }
                    }
                }
        }
    }
}

enum QuoteStyle: String, CaseIterable, Identifiable {
    case tan, dark

    var id: String { rawValue }

    var background: Color {
        switch self {
        case .tan: return Color(hex: 0xD7B785)
        case .dark: return Color(hex: 0x293850)
        }
    }

    var foreground: Color {
        switch self {
        case .tan: return Color(hex: 0x332415)
        case .dark: return Color(hex: 0xF1E7D3)
        }
    }

    var name: String {
        switch self {
        case .tan: return "Tan card"
        case .dark: return "Dark card"
        }
    }
}

struct QuoteCardView: View {
    let style: QuoteStyle
    let text: String
    let author: String
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\u{201C}" + text.replacingOccurrences(of: "\n", with: " ") + "\u{201D}")
                .font(.system(size: 24, design: .serif).italic())
                .minimumScaleFactor(0.4)
                .frame(maxWidth: .infinity, alignment: .topLeading)
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 2) {
                if !author.isEmpty {
                    Text("\u{2014}" + author)
                        .font(.system(size: 15, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 13))
                    .opacity(0.8)
            }
        }
        .foregroundStyle(style.foreground)
        .padding(30)
        .background(style.background)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

struct QuoteCardSheet: View {
    @Environment(\.dismiss) private var dismiss
    let text: String
    let author: String
    let title: String
    @State private var choice: QuoteStyle = .tan
    @State private var rendered: Image?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Share quote")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x111111))
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(Color(hex: 0x111111))
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Close")
                }
                .padding(.top, 12)

                ForEach(QuoteStyle.allCases) { style in
                    Button { choice = style } label: {
                        QuoteCardView(style: style, text: text, author: author, title: title)
                            .frame(height: 300)
                            .overlay(
                                RoundedRectangle(cornerRadius: 18)
                                    .strokeBorder(choice == style ? Color(hex: 0x33527D) : Color.clear, lineWidth: 3)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(style.name)
                    .accessibilityAddTraits(choice == style ? .isSelected : [])
                }
            }
            .padding(.horizontal, 24)
        }
        .safeAreaInset(edge: .bottom) {
            shareButton
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(Color(hex: 0xF4F0E9))
        }
        .background(Color(hex: 0xF4F0E9).ignoresSafeArea())
        .preferredColorScheme(.light)
        .task(id: choice) { await render() }
    }

    @ViewBuilder
    private var shareButton: some View {
        if let rendered {
            ShareLink(item: rendered, preview: SharePreview("Quote card", image: rendered)) {
                shareLabel
            }
        } else {
            shareLabel.opacity(0.4)
        }
    }

    private var shareLabel: some View {
        Text("Share")
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color(hex: 0x23344F)))
    }

    @MainActor
    private func render() {
        let renderer = ImageRenderer(
            content: QuoteCardView(style: choice, text: text, author: author, title: title)
                .frame(width: 342, height: 300)
        )
        renderer.scale = 3
        if let image = renderer.uiImage {
            rendered = Image(uiImage: image)
        }
    }
}
