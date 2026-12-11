import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct BookshelfView: View {
    @Binding var incomingURLs: [URL]
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Query(sort: [SortDescriptor(\Book.sortOrder), SortDescriptor(\Book.addedAt, order: .reverse)])
    private var books: [Book]
    @AppStorage("defaultCoverStyle") private var coverStyleRaw = CoverStyle.classic.rawValue

    @State private var favoritesOnly = false
    @State private var searchText = ""
    @State private var isSearching = false
    @State private var bookToEdit: Book?
    @State private var showMenu = false
    @State private var showImporter = false
    @State private var showCoverDialog = false
    @State private var showSettings = false
    @State private var showDeleteSelected = false
    @State private var selecting = false
    @State private var selection = Set<UUID>()
    @State private var openBook: Book?
    @State private var bookToDelete: Book?
    @State private var importNote: String?

    private let isPad = UIDevice.current.userInterfaceIdiom == .pad

    private var visibleBooks: [Book] {
        books.filter { book in
            if favoritesOnly && !book.isFavorite { return false }
            let q = searchText.trimmingCharacters(in: .whitespaces)
            if q.isEmpty { return true }
            return book.title.localizedCaseInsensitiveContains(q)
                || book.author.localizedCaseInsensitiveContains(q)
        }
    }

    private var lastRead: Book? {
        books
            .filter { $0.lastOpened != nil }
            .max { ($0.lastOpened ?? .distantPast) < ($1.lastOpened ?? .distantPast) }
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topTrailing) {
                WoodBackground()

                VStack(spacing: 0) {
                    ShelfAppBar(
                        favoritesOnly: $favoritesOnly,
                        searchText: $searchText,
                        isSearching: $isSearching,
                        horizontalInset: isPad ? 24 : 16,
                        onMore: { showMenu.toggle() }
                    )
                    ScrollView {
                        shelves(width: proxy.size.width)
                    }
                    .overlay { emptyState }
                }
                .overlay(alignment: .bottomTrailing) {
                    if !selecting, let book = lastRead {
                        fab(book: book)
                            .padding(.trailing, 20)
                            .padding(.bottom, 16)
                    }
                }

                if isPad {
                    HStack {
                        Rectangle().fill(theme.rail).frame(width: 14)
                        Spacer()
                        Rectangle().fill(theme.rail).frame(width: 14)
                    }
                    .padding(.top, proxy.safeAreaInsets.top + 54)
                    .allowsHitTesting(false)
                    .ignoresSafeArea(edges: .bottom)
                }

                if showMenu {
                    Color.clear
                        .contentShape(Rectangle())
                        .ignoresSafeArea()
                        .onTapGesture { showMenu = false }
                    OverflowMenuView(items: menuItems)
                        .padding(.top, proxy.safeAreaInsets.top + 50)
                        .padding(.trailing, 16)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if selecting { selectionBar }
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.pdf, .epub],
            allowsMultipleSelection: true
        ) { result in
            if case .success(let urls) = result { importURLs(urls) }
        }
        .onChange(of: incomingURLs) { _, urls in
            guard !urls.isEmpty else { return }
            incomingURLs = []
            importURLs(urls)
        }

        .background {
            ZStack {
                Color.clear.confirmationDialog("Default cover", isPresented: $showCoverDialog) {
                    ForEach(CoverStyle.allCases) { style in
                        Button(style.name) { coverStyleRaw = style.rawValue }
                    }
                }
                Color.clear.confirmationDialog(
                    "Delete \(selection.count) book(s)?",
                    isPresented: $showDeleteSelected,
                    titleVisibility: .visible
                ) {
                    Button("Delete", role: .destructive) { deleteSelection() }
                }
                Color.clear.confirmationDialog(
                    "Delete this book?",
                    isPresented: Binding(get: { bookToDelete != nil }, set: { if !$0 { bookToDelete = nil } }),
                    titleVisibility: .visible,
                    presenting: bookToDelete
                ) { book in
                    Button("Delete \u{201C}\(book.title)\u{201D}", role: .destructive) {
                        BookImporter.delete(book, context: context)
                    }
                }
                Color.clear.sheet(isPresented: Binding(get: { bookToEdit != nil }, set: { if !$0 { bookToEdit = nil } })) {
                    if let book = bookToEdit {
                        EditBookInfoSheet(book: book).themed()
                    }
                }
                Color.clear.alert(
                    "Import",
                    isPresented: Binding(get: { importNote != nil }, set: { if !$0 { importNote = nil } })
                ) {
                    Button("OK", role: .cancel) {}
                } message: {
                    Text(importNote ?? "")
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(
                format: nil,
                onImport: {
                    showSettings = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { showImporter = true }
                },
                onRebuildCovers: {
                    Task { await BookImporter.rebuildCovers(books, context: context) }
                }
            )
            .themed()
        }
        .fullScreenCover(isPresented: Binding(
            get: { openBook != nil },
            set: { if !$0 { openBook = nil } }
        )) {
            Group {
                if let book = openBook {
                    if book.format == .pdf {
                        ReaderView(book: book) { openBook = nil }
                    } else {
                        EPUBReaderView(book: book) { openBook = nil }
                    }
                }
            }
            .themed()
        }
    }

    private var menuItems: [OverflowItem] {
        [
            OverflowItem(title: "Import Books") { showMenu = false; showImporter = true },
            OverflowItem(title: "Set default cover") { showMenu = false; showCoverDialog = true },
            OverflowItem(title: "Rebuild book covers") {
                showMenu = false
                Task { await BookImporter.rebuildCovers(books, context: context) }
            },
            OverflowItem(title: "Open a random book") {
                showMenu = false
                if let book = books.randomElement() { open(book) }
            },
            OverflowItem(title: "Select books") {
                showMenu = false
                selecting = true
                selection = []
            },
            OverflowItem(title: "Settings") { showMenu = false; showSettings = true }
        ]
    }

    private func importURLs(_ urls: [URL]) {
        Task {
            let summary = await BookImporter.importFiles(urls, into: context, existing: books)
            importNote = importMessage(summary)
        }
    }

    private func importMessage(_ summary: BookImporter.ImportSummary) -> String? {
        var parts: [String] = []
        if summary.added > 0, summary.duplicates > 0 || summary.failed > 0 {
            parts.append("Added \(summary.added).")
        }
        if summary.duplicates > 0 {
            parts.append(summary.duplicates == 1
                ? "1 book is already on your shelf."
                : "\(summary.duplicates) books are already on your shelf.")
        }
        if summary.failed > 0 {
            parts.append(summary.failed == 1
                ? "1 file couldn\u{2019}t be imported. Only EPUB and PDF files are supported."
                : "\(summary.failed) files couldn\u{2019}t be imported. Only EPUB and PDF files are supported.")
        }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }

    @ViewBuilder
    private var emptyState: some View {
        let filtering = !books.isEmpty
        if visibleBooks.isEmpty {
            VStack(spacing: 14) {
                if filtering {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 34, weight: .regular))
                        .foregroundStyle(theme.accent)
                } else {
                    ManervanaLogo()
                        .frame(width: 110)
                }
                Text(filtering
                     ? (favoritesOnly && searchText.isEmpty ? "No favorites yet" : "No matches")
                     : "Your shelf is empty")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(theme.textPrimary)
                Text(filtering
                     ? (favoritesOnly && searchText.isEmpty
                        ? "Tap the heart while reading to add a book here."
                        : "Try a different title or author.")
                     : "Import an EPUB or PDF to start reading. You can also open files from the Files app, Mail or Safari.")
                    .font(.system(size: 14))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(theme.textSecondary)
                Button {
                    if filtering {
                        favoritesOnly = false
                        searchText = ""
                        isSearching = false
                    } else {
                        showImporter = true
                    }
                } label: {
                    Text(filtering ? "Show All Books" : "Import Books")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(theme.onAccent)
                        .padding(.horizontal, 26)
                        .frame(minHeight: 48)
                        .background(Capsule().fill(theme.accent))
                }
                .accessibilityLabel(filtering ? "Show all books" : "Import books")
            }
            .padding(26)
            .frame(maxWidth: 360)
            .glassSurface(tint: theme.panelSurface, opacity: 0.78, radius: 26)
            .padding(.horizontal, 24)
            .padding(.bottom, 60)
        }
    }

    private func shelves(width: CGFloat) -> some View {
        let gap: CGFloat = isPad ? 40 : 24
        let inset: CGFloat = isPad ? 48 : 24
        let available = max(width - inset * 2, 98)
        let columns = isPad
            ? max(1, Int((available + gap) / (98 + gap)))
            : max(3, Int((available + gap) / (98 + gap)))
        let coverWidth = isPad
            ? CGFloat(98)
            : (available - gap * CGFloat(columns - 1)) / CGFloat(columns)
        let items = visibleBooks
        let rowCount = max(4, Int(ceil(Double(items.count) / Double(columns))))

        return VStack(spacing: isPad ? 30 : 12) {
            ForEach(0..<rowCount, id: \.self) { row in
                let nextRowFirst: Book? = (row + 1) * columns < items.count ? items[(row + 1) * columns] : nil
                ShelfRow(
                    ledge: theme.ledge,
                    gap: gap,
                    inset: inset,
                    onDropToEnd: { id in move(id, before: nextRowFirst) }
                ) {
                    ForEach(Array(items.dropFirst(row * columns).prefix(columns)), id: \.id) { book in
                        BookCoverView(
                            book: book,
                            width: coverWidth,
                            isSelecting: selecting,
                            isSelected: selection.contains(book.id),
                            onFavorite: { book.isFavorite.toggle(); try? context.save() },
                            onDelete: { bookToDelete = book },
                            onEditInfo: { bookToEdit = book },
                            onMoveToStart: { move(book.id, before: books.first) },
                            onMoveToEnd: { move(book.id, before: nil) }
                        )
                        .onTapGesture { tap(book) }
                        .draggable(book.id.uuidString)
                        .dropDestination(for: String.self) { dropped, _ in
                            guard let raw = dropped.first, let id = UUID(uuidString: raw) else { return false }
                            move(id, before: book)
                            return true
                        }
                    }
                }
            }
        }
        .padding(.top, isPad ? 26 : 18)
        .padding(.bottom, 96)
    }

    private func move(_ id: UUID, before target: Book?) {
        if target?.id == id { return }
        var order = books
        guard let from = order.firstIndex(where: { $0.id == id }) else { return }
        let moving = order.remove(at: from)
        if let target, let to = order.firstIndex(where: { $0.id == target.id }) {
            order.insert(moving, at: to)
        } else {
            order.append(moving)
        }
        for (index, book) in order.enumerated() { book.sortOrder = index }
        try? context.save()
    }

    private func fab(book: Book) -> some View {
        Button { open(book) } label: {
            Image(systemName: "book")
                .font(.system(size: 24))
                .foregroundStyle(theme.icon)
                .frame(width: 56, height: 56)
                .glassSurface(tint: theme.panelSurface, opacity: 0.8, radius: 28)
        }
        .accessibilityLabel("Continue reading")
    }

    private var selectionBar: some View {
        HStack {
            Button("Done") { selecting = false; selection.removeAll() }
            Spacer()
            Button("Select all") { selection = Set(books.map { $0.id }) }
            Spacer()
            Button("Delete (\(selection.count))", role: .destructive) { showDeleteSelected = true }
                .disabled(selection.isEmpty)
        }
        .foregroundStyle(theme.textPrimary)
        .padding(.horizontal, 20)
        .frame(height: 52)
        .background { GlassBar(tint: theme.panelSurface, edge: .bottom) }
    }

    private func tap(_ book: Book) {
        if selecting {
            if selection.contains(book.id) { selection.remove(book.id) } else { selection.insert(book.id) }
        } else {
            open(book)
        }
    }

    private func open(_ book: Book) {
        book.lastOpened = Date()
        try? context.save()
        openBook = book
    }

    private func deleteSelection() {
        for book in books where selection.contains(book.id) {
            BookImporter.delete(book, context: context)
        }
        selection.removeAll()
        selecting = false
    }
}
