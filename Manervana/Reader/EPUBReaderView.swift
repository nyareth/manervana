import SwiftUI
import SwiftData
import ReadiumShared

private struct NavigatorHost: UIViewControllerRepresentable {
    let navigator: UIViewController

    func makeUIViewController(context: Context) -> UIViewController { navigator }
    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}
}

struct EPUBReaderView: View {
    let book: Book
    var onClose: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var controller = EPUBController()
    @StateObject private var hub = SelectionHub()
    @Query private var highlights: [Highlight]
    @AppStorage(PrefKey.paper) private var paperRaw = PaperColour.white.rawValue
    @AppStorage(PrefKey.fontScale) private var fontScale = 1.0
    @AppStorage(PrefKey.margins) private var marginsRaw = PageMargins.normal.rawValue
    @AppStorage(PrefKey.lineSpacing) private var spacingRaw = LineSpacing.normal.rawValue
    @AppStorage(PrefKey.fontFamily) private var fontRaw = ReaderFont.serif.rawValue
    @AppStorage(PrefKey.pageMode) private var modeRaw = PageMode.one.rawValue
    @AppStorage(PrefKey.pageBrightness) private var brightness = 1.0
    @State private var viewSize: CGSize = .zero
    @State private var chromeVisible = false
    @State private var sheet: ReaderSheet?
    @State private var contentsOpen = false
    @State private var tocEntries: [EPUBTocEntry] = []
    @State private var tocLoaded = false
    @State private var lastScrubPosition = -1

    init(book: Book, onClose: @escaping () -> Void) {
        self.book = book
        self.onClose = onClose
        let bookID = book.id
        _highlights = Query(filter: #Predicate<Highlight> { $0.bookID == bookID }, sort: \.createdAt)
    }

    private var count: Int { controller.positionCount }
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private var mode: PageMode {
        (PageMode(rawValue: modeRaw) ?? .one).effective(isPad: isPad, size: viewSize)
    }
    private var isBookmarked: Bool { book.bookmarks.contains(String(controller.currentPosition)) }

    var body: some View {
        ZStack {
            WoodBackground()
            if let navigator = controller.navigator {
                NavigatorHost(navigator: navigator).ignoresSafeArea().pageBrightness(brightness)
            } else if let message = controller.loadError {
                Text(message).foregroundStyle(.secondary)
            } else {
                ProgressView()
            }

            if mode == .two {
                SpreadGutter()
            }

            ReaderStatusBar(
                chapter: statusInfo.chapter,
                position: statusInfo.position,
                percent: controller.fraction,
                visible: !chromeVisible && !contentsOpen
            )

            ReaderChrome(
                title: book.title,
                isFavorite: book.isFavorite,
                fraction: controller.fraction,
                canGoPrevious: controller.currentPosition > 1,
                canGoNext: controller.currentPosition < max(count, 1),
                isBookmarked: isBookmarked,
                visible: chromeVisible,
                onBack: close,
                onToggleFavorite: { book.isFavorite.toggle(); try? context.save() },
                onPrevious: { controller.previous() },
                onNext: { controller.next() },
                onScrub: scrub,
                onStep: { step in controller.go(toPosition: controller.currentPosition + step) },
                onContents: openContents,
                onSearch: { sheet = .search },
                onBookmark: toggleBookmark,
                onDisplay: { sheet = .display }
            )

            if contentsOpen {
                ContentsDrawerLayer(
                    bookTitle: book.title,
                    items: tocItems,
                    isLoaded: tocLoaded,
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
        .task {
            controller.onTap = { handleTap() }
            controller.onSelection = { hub.context = $0 }
            controller.onHighlightTap = { id, rect in showHighlight(id, rect) }
            controller.onLocation = { locator in
                book.locator = try? locator.jsonString()
                if let progress = locator.locations.totalProgression { book.progress = progress }
            }
            await controller.load(book: book)
            applyPreferences()
            controller.applyDecorations(highlights)
            if !tocLoaded {
                tocEntries = await controller.contents()
                tocLoaded = true
            }
        }
        .onChange(of: paperRaw + String(fontScale) + fontRaw + marginsRaw + spacingRaw + mode.rawValue) {
            applyPreferences()
        }
        .sheet(item: $sheet, onDismiss: hideChrome) { current in
            switch current {
            case .search: EPUBSearchSheet(controller: controller).themed()
            case .display: SettingsView(format: book.format).themed()
            }
        }
        .selectionUI(
            hub: hub,
            book: book,
            styles: [.highlight, .underline],
            apply: applyHighlight,
            delete: deleteHighlight,
            dismiss: dismissSelection
        )
        .onDisappear { try? context.save() }
    }

    private func applyPreferences() {
        controller.applyPreferences(
            paper: PaperColour(rawValue: paperRaw) ?? .white,
            scale: fontScale,
            font: ReaderFont(rawValue: fontRaw) ?? .serif,
            margins: PageMargins(rawValue: marginsRaw) ?? .normal,
            spacing: LineSpacing(rawValue: spacingRaw) ?? .normal,
            mode: mode,
            isPad: isPad
        )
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

    private func showHighlight(_ id: UUID, _ rect: CGRect) {
        guard let h = highlights.first(where: { $0.id == id }) else { return }
        hub.context = SelectionContext(text: h.text, rect: rect, locator: h.locator, existingID: h.id)
    }

    private func applyHighlight(style: HighlightStyle, color: HighlightColor) -> Highlight? {
        guard let selection = hub.context else { return nil }
        let result: Highlight
        if let id = selection.existingID, let existing = highlights.first(where: { $0.id == id }) {
            existing.style = style
            existing.color = color
            result = existing
        } else {
            result = Highlight(bookID: book.id, text: selection.text, locator: selection.locator, color: color, style: style)
            context.insert(result)
        }
        try? context.save()
        var all = highlights.filter { $0.id != result.id }
        all.append(result)
        controller.applyDecorations(all)
        return result
    }

    private func deleteHighlight() {
        guard let id = hub.context?.existingID,
              let h = highlights.first(where: { $0.id == id }) else { return }
        let remaining = highlights.filter { $0.id != id }
        context.delete(h)
        try? context.save()
        controller.applyDecorations(remaining)
        dismissSelection()
    }

    private func scrub(_ value: Double) {
        guard count > 1 else { return }
        let position = Int((value * Double(count - 1)).rounded()) + 1
        guard position != lastScrubPosition else { return }
        lastScrubPosition = position
        controller.go(toPosition: position)
    }

    private func toggleBookmark() {
        let key = String(controller.currentPosition)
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
        if !tocLoaded {
            Task {
                tocEntries = await controller.contents()
                tocLoaded = true
            }
        }
    }

    private func closeContents() {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.28)) { contentsOpen = false }
        hideChrome()
    }

    private var tocItems: [ContentsItem] {
        let currentOffset = tocEntries.firstIndex { $0.href != nil && $0.href == controller.currentHref }
        return tocEntries.enumerated().map { offset, entry in
            ContentsItem(title: entry.title, depth: entry.depth, isCurrent: offset == currentOffset) {
                if let locator = entry.locator { controller.go(to: locator) }
                closeContents()
            }
        }
    }

    private var statusInfo: (chapter: String, position: String) {
        let fallback = controller.currentTitle ?? book.title
        guard !tocEntries.isEmpty else { return (fallback, "") }
        let tops = tocEntries.filter { $0.depth == 0 }
        var lastTop = -1
        for entry in tocEntries {
            if entry.depth == 0 { lastTop += 1 }
            let hrefMatch = entry.href != nil && entry.href == controller.currentHref
            let titleMatch = controller.currentTitle != nil && entry.title == controller.currentTitle
            if hrefMatch || titleMatch {
                let index = max(lastTop, 0)
                if index < tops.count { return (tops[index].title, " (\(index + 1)/\(tops.count))") }
                break
            }
        }
        return (fallback, "")
    }

    private var highlightItems: [HighlightItem] {
        highlights.map { h in
            HighlightItem(
                color: h.color.color,
                styleIcon: h.style.systemImage,
                snippet: h.text,
                note: h.note,
                action: {
                    if let locator = try? Locator(jsonString: h.locator) { controller.go(to: locator) }
                    closeContents()
                },
                delete: {
                    let remaining = highlights.filter { $0.id != h.id }
                    context.delete(h)
                    try? context.save()
                    controller.applyDecorations(remaining)
                }
            )
        }
    }

    private var bookmarkItems: [BookmarkItem] {
        book.bookmarks
            .sorted { (Int($0) ?? 0) < (Int($1) ?? 0) }
            .map { key in
                BookmarkItem(
                    label: "Page \(key)",
                    action: {
                        controller.go(toPosition: Int(key) ?? 1)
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

struct EPUBSearchSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var controller: EPUBController
    @State private var query = ""
    @State private var hits: [EPUBSearchHit] = []
    @State private var searching = false
    @State private var searched = false

    var body: some View {
        NavigationStack {
            List {
                if searching { ProgressView() }
                if searched && !searching && hits.isEmpty {
                    Text("No results").foregroundStyle(.secondary)
                }
                ForEach(hits) { hit in
                    Button {
                        controller.go(to: hit.locator)
                        dismiss()
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(hit.snippet).lineLimit(2)
                            if !hit.chapter.isEmpty {
                                Text(hit.chapter).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always))
            .onSubmit(of: .search) {
                searching = true
                searched = true
                hits = []
                Task {
                    hits = await controller.search(query)
                    searching = false
                }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}
