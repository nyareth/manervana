import Foundation
import PDFKit

struct OutlineEntry: Identifiable {
    let id = UUID()
    let title: String
    let depth: Int
    let page: PDFPage?
}

final class PDFController: ObservableObject {
    let document: PDFDocument?
    weak var view: PDFView?
    var curlGo: ((Int, Bool) -> Void)?
    var curlStep: ((Int) -> Void)?

    init(url: URL) {
        document = PDFDocument(url: url)
    }

    var pageCount: Int { document?.pageCount ?? 0 }

    func go(toIndex index: Int) {
        guard let document, document.pageCount > 0 else { return }
        let clamped = min(max(index, 0), document.pageCount - 1)
        if let curlGo { curlGo(clamped, false); return }
        if let page = document.page(at: clamped) { view?.go(to: page) }
    }

    func go(to page: PDFPage) {
        if let curlGo, let document { curlGo(document.index(for: page), false); return }
        view?.go(to: page)
    }

    func jump(to selection: PDFSelection) {
        if let curlGo, let document, let page = selection.pages.first {
            curlGo(document.index(for: page), false)
            return
        }
        view?.setCurrentSelection(selection, animate: true)
        view?.go(to: selection)
    }

    func next() {
        if let curlStep { curlStep(1); return }
        view?.goToNextPage(nil)
    }

    func previous() {
        if let curlStep { curlStep(-1); return }
        view?.goToPreviousPage(nil)
    }

    func pageLabel(_ index: Int) -> String {
        document?.page(at: index)?.label ?? String(index + 1)
    }

    func outline() -> [OutlineEntry] {
        var result: [OutlineEntry] = []
        func walk(_ node: PDFOutline, depth: Int) {
            for i in 0..<node.numberOfChildren {
                guard let child = node.child(at: i) else { continue }
                result.append(OutlineEntry(
                    title: child.label ?? "Untitled",
                    depth: depth,
                    page: child.destination?.page
                ))
                walk(child, depth: depth + 1)
            }
        }
        if let root = document?.outlineRoot { walk(root, depth: 0) }
        return result
    }
}

final class PDFSearchModel: NSObject, ObservableObject, PDFDocumentDelegate {
    struct Hit: Identifiable {
        let id = UUID()
        let selection: PDFSelection
        let snippet: String
        let pageLabel: String
    }

    @Published var hits: [Hit] = []
    @Published var isSearching = false
    private weak var document: PDFDocument?
    private let limit = 200

    func search(_ text: String, in document: PDFDocument?) {
        self.document?.cancelFindString()
        hits = []
        let query = text.trimmingCharacters(in: .whitespaces)
        guard let document, !query.isEmpty else { isSearching = false; return }
        self.document = document
        document.delegate = self
        isSearching = true
        document.beginFindString(query, withOptions: .caseInsensitive)
    }

    func cancel() {
        document?.cancelFindString()
        isSearching = false
    }

    func didMatchString(_ instance: PDFSelection) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if self.hits.count >= self.limit {
                self.document?.cancelFindString()
                return
            }
            let context = (instance.copy() as? PDFSelection) ?? instance
            context.extend(atStart: 30)
            context.extend(atEnd: 30)
            let snippet = (context.string ?? instance.string ?? "")
                .replacingOccurrences(of: "\n", with: " ")
            let label = instance.pages.first?.label ?? ""
            self.hits.append(Hit(selection: instance, snippet: snippet, pageLabel: label))
        }
    }

    func documentDidEndDocumentFind(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in self?.isSearching = false }
    }
}

struct PDFHighlightPart: Codable {
    var page: Int
    var rects: [CGRect]

    static func decode(_ json: String) -> PDFHighlightPart? {
        guard let data = json.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(PDFHighlightPart.self, from: data)
    }

    var json: String {
        guard let data = try? JSONEncoder().encode(self) else { return "" }
        return String(data: data, encoding: .utf8) ?? ""
    }
}

extension PDFController {
    static let annotationPrefix = "manervana:"

    static func tag(_ id: UUID) -> String { annotationPrefix + id.uuidString }

    func clearSelection() { view?.clearSelection() }

    func selectionInfo() -> (text: String, rect: CGRect, parts: [PDFHighlightPart])? {
        guard let view, let document, let selection = view.currentSelection,
              let text = selection.string?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else { return nil }

        var byPage: [Int: [CGRect]] = [:]
        for line in selection.selectionsByLine() {
            for page in line.pages {
                let bounds = line.bounds(for: page)
                if bounds.isEmpty { continue }
                byPage[document.index(for: page), default: []].append(bounds)
            }
        }
        guard !byPage.isEmpty else { return nil }

        let parts = byPage.keys.sorted().map { PDFHighlightPart(page: $0, rects: byPage[$0] ?? []) }
        var rect = CGRect.null
        for part in parts {
            guard let page = document.page(at: part.page) else { continue }
            for r in part.rects { rect = rect.union(view.convert(r, from: page)) }
        }
        return (text, rect, parts)
    }

    func addAnnotation(id: UUID, part: PDFHighlightPart, style: HighlightStyle, color: HighlightColor) {
        guard let page = document?.page(at: part.page), let first = part.rects.first else { return }
        let union = part.rects.dropFirst().reduce(first) { $0.union($1) }

        if style == .wavy {
            let wavy = WavyAnnotation(bounds: union, rects: part.rects, color: color.uiColor)
            wavy.userName = Self.tag(id)
            page.addAnnotation(wavy)
            view?.annotationsChanged(on: page)
            return
        }

        let subtype: PDFAnnotationSubtype
        switch style {
        case .highlight: subtype = .highlight
        case .underline: subtype = .underline
        case .strike: subtype = .strikeOut
        case .wavy: subtype = .underline
        }

        let annotation = PDFAnnotation(bounds: union, forType: subtype, withProperties: nil)
        annotation.quadrilateralPoints = part.rects.flatMap { r -> [NSValue] in
            let x0 = r.minX - union.minX
            let x1 = r.maxX - union.minX
            let y0 = r.minY - union.minY
            let y1 = r.maxY - union.minY
            return [
                NSValue(cgPoint: CGPoint(x: x0, y: y1)),
                NSValue(cgPoint: CGPoint(x: x1, y: y1)),
                NSValue(cgPoint: CGPoint(x: x0, y: y0)),
                NSValue(cgPoint: CGPoint(x: x1, y: y0))
            ]
        }
        annotation.color = style == .highlight ? color.uiColor.withAlphaComponent(0.45) : color.uiColor
        annotation.userName = Self.tag(id)
        page.addAnnotation(annotation)
        view?.annotationsChanged(on: page)
    }

    func removeAnnotation(id: UUID, page index: Int) {
        guard let page = document?.page(at: index) else { return }
        for annotation in page.annotations where annotation.userName == Self.tag(id) {
            page.removeAnnotation(annotation)
        }
        view?.annotationsChanged(on: page)
    }
}

final class WavyAnnotation: PDFAnnotation {
    private var lineRects: [CGRect] = []
    private var strokeColor: UIColor = .systemBlue

    convenience init(bounds: CGRect, rects: [CGRect], color: UIColor) {
        self.init(bounds: bounds, forType: .stamp, withProperties: nil)
        lineRects = rects
        strokeColor = color
    }

    override func draw(with box: PDFDisplayBox, in context: CGContext) {
        context.saveGState()
        context.setStrokeColor(strokeColor.cgColor)
        context.setLineWidth(1)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        for rect in lineRects {
            let baseline = rect.minY + 1.8
            var x = rect.minX
            var up = true
            context.move(to: CGPoint(x: x, y: baseline))
            while x < rect.maxX {
                x += 2
                context.addLine(to: CGPoint(x: min(x, rect.maxX), y: baseline + (up ? 1.6 : -1.6)))
                up.toggle()
            }
        }
        context.strokePath()
        context.restoreGState()
    }
}
