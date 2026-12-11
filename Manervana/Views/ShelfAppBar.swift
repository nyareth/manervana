import SwiftUI

struct ShelfAppBar: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var favoritesOnly: Bool
    @Binding var searchText: String
    @Binding var isSearching: Bool
    var horizontalInset: CGFloat = 16
    var onMore: () -> Void

    @FocusState private var fieldFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Menu {
                Picker("Show", selection: $favoritesOnly) {
                    Text("All Books").tag(false)
                    Text("Favorites").tag(true)
                }
            } label: {
                iconCircle("line.3.horizontal")
            }
            .accessibilityLabel("Filter books")

            if isSearching {
                searchCapsule
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .opacity
                    ))
            } else {
                Spacer(minLength: 0)
                Button { setSearching(true) } label: { iconCircle("magnifyingglass") }
                    .accessibilityLabel("Search")
            }

            Button(action: onMore) { iconCircle("ellipsis") }
                .accessibilityLabel("More")
        }
        .padding(.horizontal, horizontalInset)
        .frame(height: 54)
        .frame(maxWidth: .infinity)
        .background { GlassBar(tint: theme.panelSurface, edge: .top) }
    }

    private var searchCapsule: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(theme.textSecondary)
            TextField("Search books", text: $searchText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($fieldFocused)
                .foregroundStyle(theme.textPrimary)
                .onAppear { fieldFocused = true }
            Button {
                searchText = ""
                fieldFocused = false
                setSearching(false)
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 17))
                    .foregroundStyle(theme.textSecondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Clear search and close")
        }
        .padding(.leading, 14)
        .padding(.trailing, 0)
        .frame(height: 44)
        .frame(maxWidth: .infinity)
        .glassSurface(tint: theme.icon, opacity: 0.10, radius: 22)
    }

    private func setSearching(_ value: Bool) {
        withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85)) {
            isSearching = value
        }
    }

    private func iconCircle(_ systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 18, weight: .medium))
            .foregroundStyle(theme.icon)
            .frame(width: 44, height: 44)
            .background(Circle().fill(theme.icon.opacity(0.10)))
            .overlay(Circle().strokeBorder(theme.icon.opacity(0.18), lineWidth: 1))
            .contentShape(Circle())
    }
}
