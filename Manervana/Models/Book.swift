import Foundation
import SwiftData

enum BookFormat: String, Codable {
    case epub
    case pdf
}

@Model
final class Book {
    var id: UUID
    var title: String
    var author: String
    var formatRaw: String
    var fileName: String
    @Attribute(.externalStorage) var cover: Data?
    var progress: Double
    var locator: String?
    var isFavorite: Bool
    var lastOpened: Date?
    var addedAt: Date
    var bookmarks: [String] = []
    var sortOrder: Int = 0
    var contentHash: String = ""

    var format: BookFormat {
        get { BookFormat(rawValue: formatRaw) ?? .pdf }
        set { formatRaw = newValue.rawValue }
    }

    init(title: String, author: String, format: BookFormat, fileName: String, cover: Data?) {
        self.id = UUID()
        self.title = title
        self.author = author
        self.formatRaw = format.rawValue
        self.fileName = fileName
        self.cover = cover
        self.progress = 0
        self.locator = nil
        self.isFavorite = false
        self.lastOpened = nil
        self.addedAt = Date()
    }
}
