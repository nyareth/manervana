import SwiftUI
import UIKit

enum CoverStyle: String, CaseIterable, Identifiable {
    case classic
    case ink

    var id: String { rawValue }

    var name: String {
        switch self {
        case .classic: return "Classic"
        case .ink: return "Ink"
        }
    }

    var background: Color {
        switch self {
        case .classic: return Color(hex: 0xEADCC0)
        case .ink: return Color(hex: 0x28364F)
        }
    }

    var text: Color {
        switch self {
        case .classic: return Color(hex: 0x26364F)
        case .ink: return Color(hex: 0xF4EFE5)
        }
    }
}

struct BookCoverView: View {
    let book: Book
    let width: CGFloat
    var isSelecting: Bool = false
    var isSelected: Bool = false
    var onFavorite: () -> Void
    var onDelete: () -> Void
    var onEditInfo: () -> Void = {}
    var onMoveToStart: () -> Void = {}
    var onMoveToEnd: () -> Void = {}

    @AppStorage("defaultCoverStyle") private var styleRaw = CoverStyle.classic.rawValue

    private var height: CGFloat { width * 138 / 98 }
    private var style: CoverStyle { CoverStyle(rawValue: styleRaw) ?? .classic }

    var body: some View {
        ZStack(alignment: .topLeading) {
            cover
            if book.lastOpened != nil {
                progressBadge
                    .offset(x: width - 32, y: height - 32)
            }
            if isSelecting {
                selectionMark
                    .offset(x: width - 30, y: 6)
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
        .overlay(alignment: .topLeading) {
            if !isSelecting {
                dotsMenu.offset(x: -3.5, y: height - 26.5)
            }
        }
        .shadow(color: .black.opacity(0.4), radius: 1.5, x: 0, y: 3)
        .contextMenu { bookActions }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(book.title)
        .accessibilityValue(book.lastOpened != nil ? "\(Int((book.progress * 100).rounded())) percent read" : "Not started")
    }

    @ViewBuilder
    private var cover: some View {
        if let data = book.cover, let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: width, height: height)
                .clipShape(RoundedRectangle(cornerRadius: 2))
        } else {
            RoundedRectangle(cornerRadius: 2)
                .fill(style.background)
                .frame(width: width, height: height)
                .overlay(alignment: .topLeading) {
                    Text(book.title)
                        .font(.system(size: 12, weight: .medium, design: .serif))
                        .foregroundStyle(style.text)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .frame(width: width - 16, height: 40, alignment: .topLeading)
                        .padding(.leading, 8)
                        .padding(.top, 12)
                }
        }
    }

    private var progressBadge: some View {
        Text("\(Int((book.progress * 100).rounded()))%")
            .font(.system(size: 8, weight: .semibold))
            .foregroundStyle(Color(hex: 0x1F1F1F))
            .frame(width: 28, height: 28)
            .background(Circle().fill(Color.white))
            .overlay(Circle().strokeBorder(Color(hex: 0x1FA39A), lineWidth: 3))
            .shadow(color: .black.opacity(0.25), radius: 1, x: 0, y: 1)
    }

    private var selectionMark: some View {
        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
            .font(.system(size: 22))
            .foregroundStyle(isSelected ? Color(hex: 0x1FA39A) : Color.white)
            .background(Circle().fill(Color.black.opacity(0.25)))
    }

    @ViewBuilder
    private var bookActions: some View {
        Button(book.isFavorite ? "Remove from Favorites" : "Add to Favorites", systemImage: book.isFavorite ? "star.slash" : "star", action: onFavorite)
        Button("Edit Info", systemImage: "pencil", action: onEditInfo)
        Button("Move to Start", systemImage: "arrow.up.to.line", action: onMoveToStart)
        Button("Move to End", systemImage: "arrow.down.to.line", action: onMoveToEnd)
        Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
    }

    private var dotsMenu: some View {
        Menu {
            bookActions
        } label: {
            HStack(spacing: 2) {
                ForEach(0..<3, id: \.self) { _ in
                    Circle().fill(Color.gray).frame(width: 3, height: 3)
                }
            }
            .frame(width: 32, height: 28)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("Book actions")
    }
}
