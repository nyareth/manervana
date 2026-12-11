import Foundation
import SwiftData
import SwiftUI
import UIKit

enum HighlightColor: String, CaseIterable, Identifiable {
    case olive, orange, purple, grey, blue

    var id: String { rawValue }

    var hex: UInt32 {
        switch self {
        case .olive: return 0xA3A33A
        case .orange: return 0xF2994A
        case .purple: return 0x9B6BDF
        case .grey: return 0x9AA0A6
        case .blue: return 0x56A0F5
        }
    }

    var color: Color { Color(hex: hex) }
    var uiColor: UIColor { UIColor(Color(hex: hex)) }
    var name: String { rawValue.capitalized }
}

enum HighlightStyle: String, CaseIterable, Identifiable {
    case highlight, underline, strike, wavy

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .highlight: return "highlighter"
        case .underline: return "underline"
        case .strike: return "strikethrough"
        case .wavy: return "water.waves"
        }
    }

    var name: String {
        switch self {
        case .highlight: return "Highlight"
        case .underline: return "Underline"
        case .strike: return "Strikethrough"
        case .wavy: return "Wavy underline"
        }
    }
}

@Model
final class Highlight {
    var id: UUID
    var bookID: UUID
    var text: String
    var locator: String
    var colorRaw: String
    var styleRaw: String
    var note: String?
    var createdAt: Date

    var color: HighlightColor {
        get { HighlightColor(rawValue: colorRaw) ?? .olive }
        set { colorRaw = newValue.rawValue }
    }

    var style: HighlightStyle {
        get { HighlightStyle(rawValue: styleRaw) ?? .highlight }
        set { styleRaw = newValue.rawValue }
    }

    init(bookID: UUID, text: String, locator: String, color: HighlightColor, style: HighlightStyle) {
        self.id = UUID()
        self.bookID = bookID
        self.text = text
        self.locator = locator
        self.colorRaw = color.rawValue
        self.styleRaw = style.rawValue
        self.note = nil
        self.createdAt = Date()
    }
}
