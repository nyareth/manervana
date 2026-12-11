import SwiftUI
import SwiftData
import PDFKit

enum ReaderSheet: String, Identifiable {
    case search
    case display
    var id: String { rawValue }
}

struct ReaderView: View {
    let book: Book
    var onClose: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var controller: PDFController
    @StateObject private var hub = SelectionHub()
    @Query private var highlights: [Highlight]
    @AppStorage(PrefKey.paper) private var paperRaw = PaperColour.white.rawValue
    @AppStorage(PrefKey.pageMode) private var modeRaw = PageMode.one.rawValue
    @AppStorage(PrefKey.pageBrightness) private var brightness = 1.0
    @State private var viewSize: CGSize = .zero
    @AppStorage(PrefKey.vertical) private var vertical = true
    @State private var chromeVisible = false
    @State private var pageIndex: Int
    @State private var sheet: ReaderSheet?
    @State private var contentsOpen = false
    @State private var outlineCache: [OutlineEntry] = []
    @State private var lastScrubIndex = -1
    private let startPage: Int

    init(book: Book, onClose: @escaping () -> Void) {
        self.book = book
        self.onClose = onClose
        let start = Int(book.locator ?? "") ?? 0
        self.startPage = start
        let bookID = book.id
        _highlights = Query(filter: #Predicate<Highlight> { $0.bookID == bookID }, sort: \.createdAt)
        _pageIndex = State(initialValue: start)
        _controller = StateObject(wrappedValue: PDFController(url: BookImporter.fileURL(for: book)))
    }

    private var pageCount: Int { controller.pageCount }
    private var fraction: Double { pageCount > 1 ? Double(pageIndex) / Double(pageCount - 1) : 0 }
    private var isBookmarked: Bool { book.bookmarks.contains(String(pageIndex)) }
    private var mode: PageMode {
        (PageMode(rawValue: modeRaw) ?? .one)
            .effective(isPad: UIDevice.current.userInterfaceIdiom == .pad, size: viewSize)
    }

    var body: some View {
        ZStack {
            WoodBackground()
            Group {
                if mode != .one {
                    PDFReaderView(
                        controller: controller,
                        startPage: pageIndex,
                        onPageChange: pageChanged,
                        onTap: handleTap,
                        onSelection: { hub.context = $0 },
                        onHighlightTap: showHighlight,
                        mode: mode,
                        vertical: vertical
                    )
                } else {
                    PDFCurlView(
                        controller: controller,
                        startPage: pageIndex,
                        onPageChange: pageChanged,
                        onTap: handleTap,
                        onSelection: { hub.context = $0 },
                        onHighlightTap: showHighlight
                    )
                }
            }
            .ignoresSafeArea()
            .paperTint(PaperColour(rawValue: paperRaw) ?? .white)
            .pageBrightness(brightness)

            if mode == .two {
                SpreadGutter()
            }

            ReaderStatusBar(
                chapter: statusInfo.chapter,
                position: statusInfo.position,
                percent: fraction,
                visible: !chromeVisible && !contentsOpen
            )

            ReaderChrome(
                title: book.title,
                isFavorite: book.isFavorite,
                fraction: fraction,
                canGoPrevious: pageIndex > 0,
                canGoNext: pageIndex < pageCount - 1,
                isBookmarked: isBookmarked,
                visible: chromeVisible,
                onBack: close,
                onToggleFavorite: { book.isFavorite.toggle(); try? context.save() },
                onPrevious: { controller.previous() },
                onNext: { controller.next() },
                onScrub: scrub,
                onStep: { step in controller.go(toIndex: pageIndex + step) },
                onContents: openContents,
                onSearch: { sheet = .search },
                onBookmark: toggleBookmark,
                onDisplay: { sheet = .display }
            )

            if contentsOpen {
                ContentsDrawerLayer(
                    bookTitle: book.title,
                    items: contentsItems,
                    isLoaded: true,
                    bookmarks: bookmarkItems,
                    highlights: highlightItems,
                    exportText: HighlightExport.markdown(title: book.title, author: book.author, highlights: highlights),
                    onClose: closeContents
                )
            }
        }
        .trackSize($viewSize)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .accessibilityAction(named: Text(chromeVisible ? "Hide reading controls" : "Show reading controls")) {
            toggleChrome()
        }
        .sheet(item: $sheet, onDismiss: hideChrome) { current in
            switch current {
            case .search: ReaderSearchSheet(controller: controller).themed()
            case .display: SettingsView(format: book.format).themed()
            }
        }
        .selectionUI(
            hub: hub,
            book: book,
            apply: applyHighlight,
            delete: deleteHighlight,
            dismiss: dismissSelection
        )
        .onAppear {
            outlineCache = controller.outline()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { restoreAnnotations() }
        }
        .onDisappear { try? context.save() }
    }

    private func handleTap() {
        if hub.context != nil {
            dismissSelection()
        } else {
            toggleChrome()
        }
    }

    private func dismissSelection() {
        controller.clearSelection()
        hub.context = nil
    }

    private func restoreAnnotations() {
        for h in highlights {
            if let part = PDFHighlightPart.decode(h.locator) {
                controller.addAnnotation(id: h.id, part: part, style: h.style, color: h.color)
            }
        }
    }

    private func showHighlight(_ id: UUID, _ rect: CGRect) {
        guard let h = highlights.first(where: { $0.id == id }) else { return }
        hub.context = SelectionContext(text: h.text, rect: rect, locator: h.locator, existingID: h.id)
    }

    private func applyHighlight(style: HighlightStyle, color: HighlightColor) -> Highlight? {
        guard let selection = hub.context else { return nil }

        if let id = selection.existingID, let existing = highlights.first(where: { $0.id == id }) {
            if let part = PDFHighlightPart.decode(existing.locator) {
                controller.removeAnnotation(id: existing.id, page: part.page)
                existing.style = style
                existing.color = color
                controller.addAnnotation(id: existing.id, part: part, style: style, color: color)
            }
            try? context.save()
            return existing
        }

        guard let data = selection.locator.data(using: .utf8),
              let parts = try? JSONDecoder().decode([PDFHighlightPart].self, from: data) else { return nil }
        var first: Highlight?
        for part in parts {
            let h = Highlight(bookID: book.id, text: selection.text, locator: part.json, color: color, style: style)
            context.insert(h)
            controller.addAnnotation(id: h.id, part: part, style: style, color: color)
            if first == nil { first = h }
        }
        try? context.save()
        return first
    }

    private func deleteHighlight() {
        guard let id = hub.context?.existingID,
              let h = highlights.first(where: { $0.id == id }) else { return }
        if let part = PDFHighlightPart.decode(h.locator) {
            controller.removeAnnotation(id: h.id, page: part.page)
        }
        context.delete(h)
        try? context.save()
        dismissSelection()
    }

    private func pageChanged(_ index: Int) {
        pageIndex = index
        book.progress = pageCount > 1 ? Double(index) / Double(pageCount - 1) : 0
        book.locator = String(index)
    }

    private func scrub(_ value: Double) {
        guard pageCount > 0 else { return }
        let index = Int((value * Double(pageCount - 1)).rounded())
        guard index != lastScrubIndex else { return }
        lastScrubIndex = index
        controller.go(toIndex: index)
    }

    private func toggleBookmark() {
        let key = String(pageIndex)
        if let i = book.bookmarks.firstIndex(of: key) {
            book.bookmarks.remove(at: i)
            UIAccessibility.post(notification: .announcement, argument: "Bookmark removed")
        } else {
            book.bookmarks.append(key)
            UIAccessibility.post(notification: .announcement, argument: "Bookmark added")
        }
    }

    private func toggleChrome() {
        guard sheet == nil, !contentsOpen else { return }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { chromeVisible.toggle() }
    }

    private func openContents() {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.28)) { contentsOpen = true }
    }

    private func closeContents() {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.28)) { contentsOpen = false }
        hideChrome()
    }

    private var contentsItems: [ContentsItem] {
        let entries = controller.outline()
        let pages: [Int?] = entries.map { entry in
            entry.page.flatMap { controller.document?.index(for: $0) }
        }
        let currentOffset = pages.enumerated().last(where: { ($0.element ?? Int.max) <= pageIndex })?.offset
        return entries.enumerated().map { offset, entry in
            ContentsItem(title: entry.title, depth: entry.depth, isCurrent: offset == currentOffset) {
                if let page = entry.page { controller.go(to: page) }
                closeContents()
            }
        }
    }

    private var statusInfo: (chapter: String, position: String) {
        let tops = outlineCache.filter { $0.depth == 0 }
        let pages = tops.map { entry in entry.page.flatMap { controller.document?.index(for: $0) } ?? Int.max }
        if let index = pages.lastIndex(where: { $0 <= pageIndex }) {
            return (tops[index].title, " (\(index + 1)/\(tops.count))")
        }
        return ("Page \(pageIndex + 1) of \(max(pageCount, 1))", "")
    }

    private var highlightItems: [HighlightItem] {
        highlights.map { h in
            HighlightItem(
                color: h.color.color,
                styleIcon: h.style.systemImage,
                snippet: h.text,
                note: h.note,
                action: {
                    if let part = PDFHighlightPart.decode(h.locator) { controller.go(toIndex: part.page) }
                    closeContents()
                },
                delete: {
                    if let part = PDFHighlightPart.decode(h.locator) {
                        controller.removeAnnotation(id: h.id, page: part.page)
                    }
                    context.delete(h)
                    try? context.save()
                }
            )
        }
    }

    private var bookmarkItems: [BookmarkItem] {
        book.bookmarks
            .sorted { (Int($0) ?? 0) < (Int($1) ?? 0) }
            .map { key in
                BookmarkItem(
                    label: "Page \(controller.pageLabel(Int(key) ?? 0))",
                    action: {
                        controller.go(toIndex: Int(key) ?? 0)
                        closeContents()
                    },
                    delete: { book.bookmarks.removeAll { $0 == key } }
                )
            }
    }

    private func hideChrome() {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { chromeVisible = false }
    }

    private func close() {
        try? context.save()
        onClose()
    }
}
