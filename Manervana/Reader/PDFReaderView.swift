import SwiftUI
import PDFKit

final class ManervanaPDFView: PDFView {
    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool { false }
}

struct PDFReaderView: UIViewRepresentable {
    let controller: PDFController
    let startPage: Int
    var onPageChange: (Int) -> Void
    var onTap: () -> Void
    var onSelection: (SelectionContext?) -> Void
    var onHighlightTap: (UUID, CGRect) -> Void
    var mode: PageMode = .scroll
    var vertical: Bool = true

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> PDFView {
        let view = ManervanaPDFView()
        view.autoScales = true
        Self.configure(view, mode: mode, vertical: vertical)
        view.backgroundColor = .clear
        view.document = controller.document
        controller.view = view

        let coordinator = context.coordinator
        coordinator.pdfView = view
        coordinator.controller = controller
        coordinator.onPageChange = onPageChange
        coordinator.onTap = onTap
        coordinator.onSelection = onSelection
        coordinator.onHighlightTap = onHighlightTap

        NotificationCenter.default.addObserver(
            coordinator,
            selector: #selector(Coordinator.pageChanged),
            name: .PDFViewPageChanged,
            object: view
        )
        NotificationCenter.default.addObserver(
            coordinator,
            selector: #selector(Coordinator.selectionChanged),
            name: .PDFViewSelectionChanged,
            object: view
        )

        let tap = UITapGestureRecognizer(target: coordinator, action: #selector(Coordinator.handleTap(_:)))
        tap.cancelsTouchesInView = false
        tap.delegate = coordinator
        view.addGestureRecognizer(tap)

        for direction in [UISwipeGestureRecognizer.Direction.left, .right] {
            let swipe = UISwipeGestureRecognizer(target: coordinator, action: #selector(Coordinator.handleSwipe(_:)))
            swipe.direction = direction
            swipe.delegate = coordinator
            view.addGestureRecognizer(swipe)
        }

        DispatchQueue.main.async { [weak view] in
            guard let view, let document = view.document, document.pageCount > 0 else {
                coordinator.restored = true
                return
            }
            let index = min(max(startPage, 0), document.pageCount - 1)
            if let page = document.page(at: index) { view.go(to: page) }
            coordinator.restored = true
            coordinator.pageChanged()
        }
        return view
    }

    static func configure(_ view: PDFView, mode: PageMode, vertical: Bool) {
        let target: PDFDisplayMode = mode == .two ? .twoUp : .singlePageContinuous
        let direction: PDFDisplayDirection = (mode == .scroll && vertical) ? .vertical : .horizontal
        let book = (mode == .two)
        guard view.displayMode != target || view.displayDirection != direction || view.displaysAsBook != book else { return }
        let current = view.currentPage
        view.displayMode = target
        view.displayDirection = direction
        view.displaysAsBook = book
        view.autoScales = true
        DispatchQueue.main.async { [weak view] in
            if let current { view?.go(to: current) }
        }
    }

    func updateUIView(_ view: PDFView, context: Context) {
        Self.configure(view, mode: mode, vertical: vertical)
        context.coordinator.onPageChange = onPageChange
        context.coordinator.onTap = onTap
        context.coordinator.onSelection = onSelection
        context.coordinator.onHighlightTap = onHighlightTap
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        weak var pdfView: PDFView?
        var controller: PDFController?
        var onPageChange: (Int) -> Void = { _ in }
        var onTap: () -> Void = {}
        var onSelection: (SelectionContext?) -> Void = { _ in }
        var onHighlightTap: (UUID, CGRect) -> Void = { _, _ in }
        var restored = false
        private var pendingSelection: DispatchWorkItem?

        @objc func selectionChanged() {
            pendingSelection?.cancel()
            guard let view = pdfView else { return }
            let text = view.currentSelection?.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if text.isEmpty {
                onSelection(nil)
                return
            }
            let work = DispatchWorkItem { [weak self] in self?.emitSelection() }
            pendingSelection = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: work)
        }

        private func emitSelection() {
            guard let info = controller?.selectionInfo() else { return }
            guard let data = try? JSONEncoder().encode(info.parts),
                  let json = String(data: data, encoding: .utf8) else { return }
            onSelection(SelectionContext(text: info.text, rect: info.rect, locator: json, existingID: nil))
        }

        @objc func pageChanged() {
            guard restored, let view = pdfView, let document = view.document,
                  let page = view.currentPage else { return }
            onPageChange(document.index(for: page))
        }

        @objc func handleSwipe(_ gesture: UISwipeGestureRecognizer) {
            guard let view = pdfView, view.displayMode == .twoUp else { return }
            if gesture.direction == .left { view.goToNextPage(nil) } else { view.goToPreviousPage(nil) }
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard gesture.state == .ended, let view = pdfView else { return }
            if PDFTapRouter.consumed(by: view, at: gesture.location(in: view), onHighlightTap: onHighlightTap) { return }
            onTap()
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
        ) -> Bool { true }

        deinit { NotificationCenter.default.removeObserver(self) }
    }
}

enum PDFTapRouter {
    static func consumed(by view: PDFView, at point: CGPoint, onHighlightTap: (UUID, CGRect) -> Void) -> Bool {
        if let selection = view.currentSelection, !(selection.string ?? "").isEmpty { return true }
        guard let page = view.page(for: point, nearest: false) else { return false }
        let pagePoint = view.convert(point, to: page)
        guard let annotation = page.annotation(at: pagePoint) else { return false }
        if annotation.type == PDFAnnotationSubtype.link.rawValue { return true }
        if let tag = annotation.userName, tag.hasPrefix(PDFController.annotationPrefix),
           let id = UUID(uuidString: String(tag.dropFirst(PDFController.annotationPrefix.count))) {
            onHighlightTap(id, view.convert(annotation.bounds, from: page))
            return true
        }
        return false
    }
}
