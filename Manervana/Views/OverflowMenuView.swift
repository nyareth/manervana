import SwiftUI

struct OverflowItem: Identifiable {
    let id = UUID()
    let title: String
    let action: () -> Void
}

struct OverflowMenuView: View {
    @Environment(\.theme) private var theme
    let items: [OverflowItem]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(items) { item in
                Button(action: item.action) {
                    Text(item.title)
                        .font(.system(size: 15))
                        .foregroundStyle(theme.textPrimary)
                        .padding(.leading, 20)
                        .padding(.trailing, 28)
                        .padding(.vertical, 13)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 8)
        .fixedSize()
        .glassSurface(tint: theme.panelSurface, opacity: 0.78, radius: 16)
    }
}
