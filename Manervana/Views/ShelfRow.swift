import SwiftUI

struct ShelfRow<Content: View>: View {
    let ledge: Color
    let gap: CGFloat
    let inset: CGFloat
    var onDropToEnd: ((UUID) -> Void)?
    let content: Content

    init(ledge: Color, gap: CGFloat, inset: CGFloat = 24, onDropToEnd: ((UUID) -> Void)? = nil, @ViewBuilder content: () -> Content) {
        self.ledge = ledge
        self.gap = gap
        self.inset = inset
        self.onDropToEnd = onDropToEnd
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: gap) {
                content
                Spacer(minLength: 0)
            }
            .padding(.horizontal, inset)
            .frame(maxWidth: .infinity, minHeight: 138, alignment: .topLeading)
            .contentShape(Rectangle())
            .dropDestination(for: String.self) { items, _ in
                guard let raw = items.first, let id = UUID(uuidString: raw) else { return false }
                onDropToEnd?(id)
                return true
            }

            Rectangle()
                .fill(ledge)
                .frame(height: 10)
                .shadow(color: .black.opacity(0.35), radius: 2, x: 0, y: 3)
        }
    }
}
