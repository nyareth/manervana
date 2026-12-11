import SwiftUI

struct ReaderTopBar: View {
    @Environment(\.theme) private var theme
    let title: String
    let isFavorite: Bool
    var onBack: () -> Void
    var onToggleFavorite: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(theme.icon)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Back")

            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(theme.textPrimary)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: onToggleFavorite) {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(isFavorite ? theme.accent : theme.icon)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(isFavorite ? "Remove from Favorites" : "Add to Favorites")
        }
        .padding(.leading, 4)
        .padding(.trailing, 8)
        .frame(height: 52)
        .frame(maxWidth: .infinity)
        .background { GlassBar(tint: theme.panelSurface, edge: .top) }
    }
}
