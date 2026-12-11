import Testing
import Foundation
import SwiftData
import UIKit
@testable import Manervana

// MARK: - Helpers

@MainActor
private func makeContext() throws -> (ModelContainer, ModelContext) {
    let container = try ModelContainer(
        for: Book.self, Highlight.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    return (container, ModelContext(container))
}

private func makePDF(_ text: String) throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".pdf")
    let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 300, height: 400))
    try renderer.writePDF(to: url) { context in
        context.beginPage()
        (text as NSString).draw(at: CGPoint(x: 20, y: 20), withAttributes: nil)
    }
    return url
}

// MARK: - PageMode

struct PageModeTests {
    private let landscape = CGSize(width: 1194, height: 834)
    private let portrait = CGSize(width: 834, height: 1194)

    @Test func twoPagesOnlyOnPadLandscape() {
        #expect(PageMode.two.effective(isPad: true, size: landscape) == .two)
        #expect(PageMode.two.effective(isPad: true, size: portrait) == .one)
        #expect(PageMode.two.effective(isPad: false, size: landscape) == .one)
    }

    @Test func otherModesAreNeverChanged() {
        for size in [landscape, portrait] {
            #expect(PageMode.scroll.effective(isPad: true, size: size) == .scroll)
            #expect(PageMode.one.effective(isPad: true, size: size) == .one)
            #expect(PageMode.scroll.effective(isPad: false, size: size) == .scroll)
        }
    }

    @Test func phonesDoNotOfferTwoPages() {
        #expect(PageMode.available(isPad: false) == [.scroll, .one])
        #expect(PageMode.available(isPad: true) == [.scroll, .one, .two])
    }
}

// MARK: - Reader preferences

struct ReaderPrefsTests {
    @Test func fontScaleIsClamped() {
        #expect(FontScale.clamp(0.1) == FontScale.range.lowerBound)
        #expect(FontScale.clamp(9) == FontScale.range.upperBound)
        #expect(FontScale.clamp(1.2) == 1.2)
    }

    @Test func fontScaleSteps() {
        #expect(FontScale.stepped(1.0, by: 1) == 1.1)
        #expect(FontScale.stepped(1.0, by: -1) == 0.9)
        #expect(FontScale.stepped(FontScale.range.upperBound, by: 1) == FontScale.range.upperBound)
        #expect(FontScale.stepped(FontScale.range.lowerBound, by: -1) == FontScale.range.lowerBound)
    }

    @Test func paperColours() {
        #expect(PaperColour.night.isDark)
        #expect(PaperColour.slate.isDark)
        #expect(!PaperColour.cream.isDark)
        #expect(PaperColour.white.cssHex == "#FFFFFF")
        #expect(PaperColour.night.textHex != PaperColour.white.textHex)
    }

    @Test func marginsAndSpacing() {
        #expect(PageMargins.narrow.factor < PageMargins.normal.factor)
        #expect(PageMargins.normal.factor < PageMargins.wide.factor)
        #expect(LineSpacing.normal.lineHeight == nil)
        #expect((LineSpacing.compact.lineHeight ?? 0) < (LineSpacing.relaxed.lineHeight ?? 0))
    }

    @Test func themeFallsBackToDefault() {
        #expect(AppTheme.resolve("not a theme") == AppTheme.defaultTheme)
        #expect(AppTheme.resolve("Desert") == .desert)
        #expect(AppTheme.allCases.count == 5)
    }
}

// MARK: - Models

struct ModelTests {
    @Test func bookFormatRoundTrips() {
        let book = Book(title: "T", author: "A", format: .pdf, fileName: "x.pdf", cover: nil)
        #expect(book.format == .pdf)
        book.format = .epub
        #expect(book.formatRaw == "epub")
        book.formatRaw = "garbage"
        #expect(book.format == .pdf)
    }

    @Test func highlightFallsBackForUnknownValues() {
        let highlight = Highlight(bookID: UUID(), text: "x", locator: "{}", color: .blue, style: .wavy)
        #expect(highlight.color == .blue)
        #expect(highlight.style == .wavy)
        highlight.colorRaw = "nope"
        highlight.styleRaw = "nope"
        #expect(highlight.color == .olive)
        #expect(highlight.style == .highlight)
    }

    @Test func markdownExportIncludesQuotesAndNotes() {
        let highlight = Highlight(bookID: UUID(), text: "Down the rabbit-hole", locator: "{}", color: .orange, style: .highlight)
        highlight.note = "Great opening"
        let markdown = HighlightExport.markdown(title: "Alice", author: "Lewis Carroll", highlights: [highlight])
        #expect(markdown.contains("# Alice"))
        #expect(markdown.contains("*Lewis Carroll*"))
        #expect(markdown.contains("> Down the rabbit-hole"))
        #expect(markdown.contains("**Note:** Great opening"))
    }

    @Test func markdownExportHandlesNoHighlights() {
        let markdown = HighlightExport.markdown(title: "Empty", author: "", highlights: [])
        #expect(markdown.contains("No highlights yet"))
        #expect(!markdown.contains("*\n"))
    }
}

// MARK: - BookImporter

@MainActor
struct BookImporterTests {
    @Test func identicalFilesShareAHash() throws {
        let a = try makePDF("same")
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".pdf")
        try FileManager.default.copyItem(at: a, to: copy)
        let other = try makePDF("different")
        #expect(BookImporter.fileHash(a) == BookImporter.fileHash(copy))
        #expect(BookImporter.fileHash(a) != BookImporter.fileHash(other))
        #expect(BookImporter.fileHash(URL(fileURLWithPath: "/nonexistent/file.pdf")) == nil)
    }

    @Test func duplicatesAreSkippedAndNewBooksGoFirst() async throws {
        let (container, context) = try makeContext()
        _ = container
        let original = try makePDF("alpha")
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".pdf")
        try FileManager.default.copyItem(at: original, to: copy)

        let first = await BookImporter.importFiles([original], into: context, existing: [])
        #expect(first.added == 1 && first.duplicates == 0)

        var books = try context.fetch(FetchDescriptor<Book>())
        let second = await BookImporter.importFiles([copy], into: context, existing: books)
        #expect(second.added == 0 && second.duplicates == 1)

        let fresh = try makePDF("beta")
        let third = await BookImporter.importFiles([fresh], into: context, existing: books)
        #expect(third.added == 1)

        books = try context.fetch(FetchDescriptor<Book>())
        #expect(books.count == 2)
        let sorted = books.sorted { $0.sortOrder < $1.sortOrder }
        #expect(sorted.first?.contentHash == BookImporter.fileHash(fresh))

        for book in books { BookImporter.delete(book, context: context) }
    }

    @Test func duplicatesInOneBatchAreSkipped() async throws {
        let (container, context) = try makeContext()
        _ = container
        let file = try makePDF("batch")
        let summary = await BookImporter.importFiles([file, file], into: context, existing: [])
        #expect(summary.added == 1 && summary.duplicates == 1)
        for book in try context.fetch(FetchDescriptor<Book>()) { BookImporter.delete(book, context: context) }
    }

    @Test func unsupportedFilesAreCountedAsFailures() async throws {
        let (container, context) = try makeContext()
        _ = container
        let text = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".txt")
        try "hello".write(to: text, atomically: true, encoding: .utf8)
        let summary = await BookImporter.importFiles([text], into: context, existing: [])
        #expect(summary.failed == 1 && summary.added == 0)
    }

    @Test func deletingABookRemovesItsHighlightsOnly() throws {
        let (container, context) = try makeContext()
        _ = container
        let doomed = Book(title: "Doomed", author: "", format: .pdf, fileName: "doomed-\(UUID().uuidString).pdf", cover: nil)
        let kept = Book(title: "Kept", author: "", format: .pdf, fileName: "kept-\(UUID().uuidString).pdf", cover: nil)
        context.insert(doomed)
        context.insert(kept)
        context.insert(Highlight(bookID: doomed.id, text: "a", locator: "{}", color: .olive, style: .highlight))
        context.insert(Highlight(bookID: doomed.id, text: "b", locator: "{}", color: .blue, style: .underline))
        context.insert(Highlight(bookID: kept.id, text: "c", locator: "{}", color: .grey, style: .strike))
        try context.save()

        BookImporter.delete(doomed, context: context)

        let remaining = try context.fetch(FetchDescriptor<Highlight>())
        #expect(remaining.count == 1)
        #expect(remaining.first?.bookID == kept.id)
        #expect(try context.fetch(FetchDescriptor<Book>()).count == 1)
    }
}
