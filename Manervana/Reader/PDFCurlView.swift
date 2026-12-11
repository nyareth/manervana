import SwiftUI
import PDFKit
import UIKit

final class PDFPageController: UIViewController {
    let index: Int
    let pdfView = ManervanaPDFView()
    private let document: PDFDocument
    private var positioned = false
    var onSelectionChanged: ((PDFPageController) -> Void)?
    var onAppear: ((PDFPageController) -> Void)?

    init(document: PDFDocument, index: Int) {
        self.document = document
        self.index = index
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        pdfView.backgroundColor = .white
        pdfView.autoScales = true
        pdfView.displayMode = .singlePage
        pdfView.displayDirection = .vertical
        pdfView.displaysPageBreaks = false
        pdfView.pageBreakMargins = .zero
        pdfView.document = document
        pdfView.frame = view.bounds
        pdfView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(pdfView)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(selectionDidChange),
            name: .PDFViewSelectionChanged,
            object: pdfView
        )
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard !positioned, view.bounds.width > 0, let page = document.page(at: index) else { return }
        positioned = true
        pdfView.go(to: page)
        lockScrolling(in: pdfView)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        onAppear?(self)
    }

    @objc private func selectionDidChange() {
        onSelectionChanged?(self)
    }

    private func lockScrolling(in root: UIView) {
        for subview in root.subviews {
            if let scroll = subview as? UIScrollView {
                scroll.isScrollEnabled = false
                scroll.bounces = false
            }
            lockScrolling(in: subview)
        }
    }

    deinit { NotificationCenter.default.removeObserver(self) }
}

struct PDFCurlView: UIViewControllerRepresentable {
    let controller: PDFController
    let startPage: Int
    var onPageChange: (Int) -> Void
    var onTap: () -> Void
    var onSelection: (SelectionContext?) -> Void
    var onHighlightTap: (UUID, CGRect) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(controller: controller) }

    func makeUIViewController(context: Context) -> UIPageViewController {
        let pageController = UIPageViewController(
            transitionStyle: .pageCurl,
            navigationOrientation: .horizontal,
            options: nil
        )
        let coordinator = context.coordinator
        coordinator.pageController = pageController
        coordinator.onPageChange = onPageChange
        coordinator.onTap = onTap
        coordinator.onSelection = onSelection
        coordinator.onHighlightTap = onHighlightTap
        pageController.dataSource = coordinator
        pageController.delegate = coordinator
        pageController.view.backgroundColor = .white

        let count = controller.pageCount
        let index = min(max(startPage, 0), max(count - 1, 0))
        if let first = coordinator.makePage(index) {
            pageController.setViewControllers([first], direction: .forward, animated: false)
        }

        controller.view = nil
        controller.curlGo = { [weak coordinator] index, animated in coordinator?.go(to: index, animated: animated) }
        controller.curlStep = { [weak coordinator] step in coordinator?.step(step) }

        let tap = UITapGestureRecognizer(target: coordinator, action: #selector(Coordinator.handleTap(_:)))
        tap.cancelsTouchesInView = false
        tap.delegate = coordinator
        pageController.view.addGestureRecognizer(tap)

        DispatchQueue.main.async { coordinator.reportCurrent() }
        return pageController
    }

    func updateUIViewController(_ pageController: UIPageViewController, context: Context) {
        context.coordinator.onPageChange = onPageChange
        context.coordinator.onTap = onTap
        context.coordinator.onSelection = onSelection
        context.coordinator.onHighlightTap = onHighlightTap
    }

    static func dismantleUIViewController(_ pageController: UIPageViewController, coordinator: Coordinator) {
        coordinator.controller.curlGo = nil
        coordinator.controller.curlStep = nil
    }

    final class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate, UIGestureRecognizerDelegate {
        let controller: PDFController
        weak var pageController: UIPageViewController?
        var onPageChange: (Int) -> Void = { _ in }
        var onTap: () -> Void = {}
        var onSelection: (SelectionContext?) -> Void = { _ in }
        var onHighlightTap: (UUID, CGRect) -> Void = { _, _ in }
        private var isTransitioning = false
        private var pendingSelection: DispatchWorkItem?

        init(controller: PDFController) { self.controller = controller }

        private var currentPage: PDFPageController? {
            pageController?.viewControllers?.first as? PDFPageController
        }

        func makePage(_ index: Int) -> PDFPageController? {
            guard let document = controller.document, index >= 0, index < document.pageCount else { return nil }
            let page = PDFPageController(document: document, index: index)
            page.onSelectionChanged = { [weak self] page in self?.selectionChanged(in: page) }
            page.onAppear = { [weak self] page in self?.controller.view = page.pdfView }
            return page
        }

        func reportCurrent() {
            if let page = currentPage {
                controller.view = page.pdfView
                onPageChange(page.index)
            }
        }

        func go(to index: Int, animated: Bool) {
            guard !isTransitioning, let pageController, let current = currentPage?.index, index != current,
                  let target = makePage(index) else { return }
            let direction: UIPageViewController.NavigationDirection = index > current ? .forward : .reverse
            if animated { isTransitioning = true }
            pageController.setViewControllers([target], direction: direction, animated: animated) { [weak self] _ in
                self?.isTransitioning = false
                self?.reportCurrent()
            }
            if !animated { DispatchQueue.main.async { [weak self] in self?.reportCurrent() } }
        }

        func step(_ delta: Int) {
            guard let current = currentPage?.index else { return }
            go(to: current + delta, animated: true)
        }

        // MARK: Selection

        private func selectionChanged(in page: PDFPageController) {
            guard page === currentPage else { return }
            controller.view = page.pdfView
            pendingSelection?.cancel()
            let text = page.pdfView.currentSelection?.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            pageController?.gestureRecognizers.forEach { $0.isEnabled = text.isEmpty }
            if text.isEmpty {
                onSelection(nil)
                return
            }
            let work = DispatchWorkItem { [weak self] in self?.emitSelection() }
            pendingSelection = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: work)
        }

        private func emitSelection() {
            guard let info = controller.selectionInfo(),
                  let data = try? JSONEncoder().encode(info.parts),
                  let json = String(data: data, encoding: .utf8) else { return }
            onSelection(SelectionContext(text: info.text, rect: info.rect, locator: json, existingID: nil))
        }

        // MARK: Data source and delegate

        func pageViewController(_ pageViewController: UIPageViewController,
                                viewControllerBefore viewController: UIViewController) -> UIViewController? {
            guard let page = viewController as? PDFPageController else { return nil }
            return makePage(page.index - 1)
        }

        func pageViewController(_ pageViewController: UIPageViewController,
                                viewControllerAfter viewController: UIViewController) -> UIViewController? {
            guard let page = viewController as? PDFPageController else { return nil }
            return makePage(page.index + 1)
        }

        func pageViewController(_ pageViewController: UIPageViewController,
                                willTransitionTo pendingViewControllers: [UIViewController]) {
            isTransitioning = true
        }

        func pageViewController(_ pageViewController: UIPageViewController,
                                didFinishAnimating finished: Bool,
                                previousViewControllers: [UIViewController],
                                transitionCompleted completed: Bool) {
            isTransitioning = false
            if completed { reportCurrent() }
        }

        // MARK: Taps

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard gesture.state == .ended, let container = gesture.view, let page = currentPage else { return }
            let x = gesture.location(in: container).x
            if x < container.bounds.width * 0.2 || x > container.bounds.width * 0.8 { return }
            let point = gesture.location(in: page.pdfView)
            if PDFTapRouter.consumed(by: page.pdfView, at: point, onHighlightTap: onHighlightTap) { return }
            onTap()
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
    }
}
