import Foundation
import PDFKit
import SwiftData
import UIKit
import CryptoKit
import ReadiumShared

typealias PDFDocument = PDFKit.PDFDocument

enum BookImporter {
    static var documentsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static func fileURL(for book: Book) -> URL {
        documentsURL.appendingPathComponent(book.fileName)
    }

    struct ImportSummary {
        var added = 0
        var duplicates = 0
        var failed = 0
    }

    static func fileHash(_ url: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        var hasher = SHA256()
        while true {
            let chunk = handle.readData(ofLength: 1 << 20)
            if chunk.isEmpty { break }
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    @MainActor
    static func importFiles(_ urls: [URL], into context: ModelContext, existing: [Book]) async -> ImportSummary {
        var summary = ImportSummary()
        var known = Set<String>()
        for book in existing {
            if book.contentHash.isEmpty, let hash = fileHash(fileURL(for: book)) { book.contentHash = hash }
            if !book.contentHash.isEmpty { known.insert(book.contentHash) }
        }
        var nextOrder = (existing.map { $0.sortOrder }.min() ?? 0) - 1

        for url in urls {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }

            let ext = url.pathExtension.lowercased()
            guard let format = BookFormat(rawValue: ext) else {
                summary.failed += 1
                continue
            }

            let hash = fileHash(url) ?? ""
            if !hash.isEmpty, known.contains(hash) {
                summary.duplicates += 1
                continue
            }

            let name = UUID().uuidString + "." + ext
            let dest = documentsURL.appendingPathComponent(name)
            do {
                try FileManager.default.copyItem(at: url, to: dest)
            } catch {
                summary.failed += 1
                continue
            }

            var title = url.deletingPathExtension().lastPathComponent
            var author = ""
            var cover: Data?

            switch format {
            case .pdf:
                if let doc = PDFDocument(url: dest) {
                    if let t = doc.documentAttributes?[PDFDocumentAttribute.titleAttribute] as? String,
                       !t.trimmingCharacters(in: .whitespaces).isEmpty {
                        title = t
                    }
                    if let a = doc.documentAttributes?[PDFDocumentAttribute.authorAttribute] as? String {
                        author = a
                    }
                    cover = thumbnail(of: doc)
                }
            case .epub:
                if let publication = try? await ReadiumService.shared.open(dest) {
                    if let t = publication.metadata.title, !t.isEmpty { title = t }
                    author = publication.metadata.authors.first?.name ?? ""
                    cover = await epubCover(publication)
                }
            }

            let book = Book(title: title, author: author, format: format, fileName: name, cover: cover)
            book.contentHash = hash
            book.sortOrder = nextOrder
            nextOrder -= 1
            context.insert(book)
            if !hash.isEmpty { known.insert(hash) }
            summary.added += 1
        }
        try? context.save()
        return summary
    }

    static func thumbnail(of doc: PDFDocument) -> Data? {
        guard let page = doc.page(at: 0) else { return nil }
        let image = page.thumbnail(of: CGSize(width: 294, height: 414), for: .mediaBox)
        return image.jpegData(compressionQuality: 0.8)
    }

    @MainActor
    static func epubCover(_ publication: Publication) async -> Data? {
        guard let image = try? await publication.cover().get() else { return nil }
        return downscaled(image, width: 294).jpegData(compressionQuality: 0.8)
    }

    static func downscaled(_ image: UIImage, width: CGFloat) -> UIImage {
        guard image.size.width > width, image.size.width > 0 else { return image }
        let size = CGSize(width: width, height: image.size.height * width / image.size.width)
        return UIGraphicsImageRenderer(size: size).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    @MainActor
    static func rebuildCovers(_ books: [Book], context: ModelContext) async {
        for book in books {
            let url = fileURL(for: book)
            switch book.format {
            case .pdf:
                if let doc = PDFDocument(url: url) { book.cover = thumbnail(of: doc) }
            case .epub:
                if let publication = try? await ReadiumService.shared.open(url) {
                    book.cover = await epubCover(publication)
                }
            }
        }
        try? context.save()
    }

    static func delete(_ book: Book, context: ModelContext) {
        let bookID = book.id
        let descriptor = FetchDescriptor<Highlight>(predicate: #Predicate { $0.bookID == bookID })
        if let orphans = try? context.fetch(descriptor) {
            for highlight in orphans { context.delete(highlight) }
        }
        try? FileManager.default.removeItem(at: fileURL(for: book))
        context.delete(book)
        try? context.save()
    }
}
