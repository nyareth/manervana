import Foundation
import Combine
import UIKit
import ReadiumShared
import ReadiumNavigator

struct EPUBTocEntry: Identifiable {
    let id = UUID()
    let title: String
    let depth: Int
    let locator: Locator?
    let href: String?
}

struct EPUBSearchHit: Identifiable {
    let id = UUID()
    let locator: Locator
    let snippet: String
    let chapter: String
}

@MainActor
final class EPUBDelegateProxy: NSObject, EPUBNavigatorDelegate {
    var onLocation: @MainActor (Locator) -> Void = { _ in }
    var onSelection: @MainActor (Selection) -> Void = { _ in }

    func navigator(_ navigator: Navigator, locationDidChange locator: Locator) {
        onLocation(locator)
    }

    func navigator(_ navigator: Navigator, presentError error: NavigatorError) {}

    func navigator(_ navigator: SelectableNavigator, shouldShowMenuForSelection selection: Selection) -> Bool {
        onSelection(selection)
        return false
    }
}

@MainActor
final class EPUBController: ObservableObject {
    @Published var navigator: EPUBNavigatorViewController?
    @Published var loadError: String?
    @Published var fraction: Double = 0
    @Published var currentPosition: Int = 1
    @Published var currentHref: String?
    @Published var currentTitle: String?

    private(set) var publication: Publication?
    private(set) var positions: [Locator] = []
    private let proxy = EPUBDelegateProxy()

    var onLocation: (Locator) -> Void = { _ in }
    var onTap: () -> Void = {}
    var onSelection: (SelectionContext) -> Void = { _ in }
    var onHighlightTap: (UUID, CGRect) -> Void = { _, _ in }

    private let decorationGroup = "highlights"

    var positionCount: Int { positions.count }

    func load(book: Book) async {
        guard navigator == nil, loadError == nil else { return }
        do {
            let pub = try await ReadiumService.shared.open(BookImporter.fileURL(for: book))
            publication = pub
            positions = (try? await pub.positions().get()) ?? []
            let initial = book.locator.flatMap { try? Locator(jsonString: $0) }
            let nav = try EPUBNavigatorViewController(
                publication: pub,
                initialLocation: initial,
                config: EPUBNavigatorViewController.Configuration()
            )
            nav.delegate = proxy
            proxy.onLocation = { [weak self] locator in
                self?.locationChanged(locator)
            }
            nav.addObserver(.tap { [weak self] _ in
                self?.onTap()
                return true
            })
            proxy.onSelection = { [weak self] selection in
                self?.selectionChanged(selection)
            }
            nav.observeDecorationInteractions(inGroup: decorationGroup) { [weak self] event in
                guard let id = UUID(uuidString: event.decoration.id) else { return }
                let rect = event.rect ?? .zero
                Task { @MainActor in self?.onHighlightTap(id, rect) }
            }
            if let position = initial?.locations.position { currentPosition = position }
            if let progress = initial?.locations.totalProgression { fraction = progress }
            navigator = nav
        } catch {
            loadError = "This book could not be opened."
        }
    }

    static func hrefKey(_ locator: Locator) -> String {
        String(describing: locator.href).components(separatedBy: "#")[0]
    }

    private func locationChanged(_ locator: Locator) {
        currentHref = Self.hrefKey(locator)
        currentTitle = locator.title
        if let progress = locator.locations.totalProgression { fraction = progress }
        if let position = locator.locations.position { currentPosition = position }
        onLocation(locator)
    }

    private func selectionChanged(_ selection: Selection) {
        let text = (selection.locator.text.highlight ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, let frame = selection.frame, let json = try? selection.locator.jsonString() else { return }
        onSelection(SelectionContext(text: text, rect: frame, locator: json, existingID: nil))
    }

    func clearSelection() {
        navigator?.clearSelection()
    }

    func applyPreferences(
        paper: PaperColour,
        scale: Double,
        font: ReaderFont,
        margins: PageMargins,
        spacing: LineSpacing,
        mode: PageMode,
        isPad: Bool
    ) {
        guard let nav = navigator else { return }
        let background: Color? = Color(hex: paper.cssHex)
        let text: Color? = Color(hex: paper.textCSSHex)
        let family: FontFamily = font == .serif ? FontFamily(rawValue: "serif") : FontFamily(rawValue: "sans-serif")
        let spread: Spread = (mode == .two && isPad) ? .always : .never
        let preferences = EPUBPreferences(
            backgroundColor: background,
            fontFamily: family,
            fontSize: FontScale.clamp(scale),
            lineHeight: spacing.lineHeight,
            pageMargins: margins.factor,
            publisherStyles: spacing == .normal ? nil : false,
            scroll: mode == .scroll,
            spread: spread,
            textColor: text
        )
        nav.submitPreferences(preferences)
    }

    func applyDecorations(_ highlights: [Highlight]) {
        guard let nav = navigator else { return }
        let items: [Decoration] = highlights.compactMap { highlight in
            guard let locator = try? Locator(jsonString: highlight.locator) else { return nil }
            let tint = highlight.color.uiColor
            let style: Decoration.Style = highlight.style == .highlight
                ? .highlight(tint: tint, isActive: false)
                : .underline(tint: tint, isActive: false)
            return Decoration(id: highlight.id.uuidString, locator: locator, style: style)
        }
        nav.apply(decorations: items, in: decorationGroup)
    }

    func go(to locator: Locator) {
        guard let nav = navigator else { return }
        Task { _ = await nav.go(to: locator) }
    }

    func go(toPosition position: Int) {
        guard !positions.isEmpty else { return }
        let index = min(max(position, 1), positions.count) - 1
        go(to: positions[index])
    }

    func go(toFraction value: Double) {
        guard positions.count > 1 else { return }
        let index = Int((value * Double(positions.count - 1)).rounded())
        go(to: positions[min(max(index, 0), positions.count - 1)])
    }

    func next() {
        guard let nav = navigator else { return }
        Task { _ = await nav.goForward() }
    }

    func previous() {
        guard let nav = navigator else { return }
        Task { _ = await nav.goBackward() }
    }

    func contents() async -> [EPUBTocEntry] {
        guard let pub = publication else { return [] }
        let links = (try? await pub.tableOfContents().get()) ?? []
        var flat: [(Link, Int)] = []
        func walk(_ items: [Link], depth: Int) {
            for link in items {
                flat.append((link, depth))
                walk(link.children, depth: depth + 1)
            }
        }
        walk(links, depth: 0)
        var result: [EPUBTocEntry] = []
        for (link, depth) in flat {
            let located = await pub.locate(link)
            result.append(EPUBTocEntry(
                title: link.title ?? "Untitled",
                depth: depth,
                locator: located,
                href: located.map { Self.hrefKey($0) }
            ))
        }
        return result
    }

    func search(_ query: String, limit: Int = 200) async -> [EPUBSearchHit] {
        guard let pub = publication, !query.isEmpty else { return [] }
        guard case .success(let iterator) = await pub.search(query: query) else { return [] }
        var hits: [EPUBSearchHit] = []
        while hits.count < limit {
            guard case .success(let page) = await iterator.next(), let collection = page else { break }
            for locator in collection.locators {
                let text = (locator.text.before ?? "") + (locator.text.highlight ?? "") + (locator.text.after ?? "")
                hits.append(EPUBSearchHit(
                    locator: locator,
                    snippet: text.replacingOccurrences(of: "\n", with: " "),
                    chapter: locator.title ?? ""
                ))
            }
        }
        return hits
    }
}
