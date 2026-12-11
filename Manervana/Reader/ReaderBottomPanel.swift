import SwiftUI

struct ReaderBottomPanel: View {
    @Environment(\.theme) private var theme
    let fraction: Double
    let canGoPrevious: Bool
    let canGoNext: Bool
    let isBookmarked: Bool
    var onPrevious: () -> Void
    var onNext: () -> Void
    var onScrub: (Double) -> Void
    var onStep: (Int) -> Void
    var onContents: () -> Void
    var onSearch: () -> Void
    var onBookmark: () -> Void
    var onDisplay: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                stepButton("chevron.left", label: "Previous page", enabled: canGoPrevious, action: onPrevious)
                ReaderProgressSlider(fraction: fraction, onScrub: onScrub, onStep: onStep)
                Text(fraction, format: .percent.precision(.fractionLength(0)))
                    .font(.system(size: 14, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(theme.textPrimary)
                    .accessibilityHidden(true)
                stepButton("chevron.right", label: "Next page", enabled: canGoNext, action: onNext)
            }

            HStack {
                action(icon: "list.bullet", title: "Contents", action: onContents)
                Spacer(minLength: 0)
                action(icon: "magnifyingglass", title: "Search", action: onSearch)
                Spacer(minLength: 0)
                action(icon: isBookmarked ? "bookmark.fill" : "bookmark", title: "Bookmark", action: onBookmark)
                    .accessibilityValue(isBookmarked ? "Bookmarked" : "Not bookmarked")
                Spacer(minLength: 0)
                displayAction
            }
        }
        .padding(.top, 8)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .background { GlassBar(tint: theme.panelSurface, edge: .bottom) }
    }

    private func stepButton(_ icon: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(theme.icon)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
        .accessibilityLabel(label)
    }

    private func action(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .frame(width: 24, height: 24)
                Text(title)
                    .font(.system(size: 10, weight: .medium))
            }
            .foregroundStyle(theme.textPrimary)
            .frame(minWidth: 64, minHeight: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(title)
    }

    private var displayAction: some View {
        Button(action: onDisplay) {
            VStack(spacing: 3) {
                Text("Aa")
                    .font(.system(size: 19, weight: .medium, design: .serif))
                    .frame(width: 24, height: 24)
                    .minimumScaleFactor(0.8)
                Text("Display")
                    .font(.system(size: 10, weight: .medium))
            }
            .foregroundStyle(theme.textPrimary)
            .frame(minWidth: 64, minHeight: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("Display")
    }
}

#Preview("Themes at 0%, 40%, 100%") {
    ScrollView {
        VStack(spacing: 12) {
            ForEach(AppTheme.allCases) { appTheme in
                ForEach([0.0, 0.4, 1.0], id: \.self) { value in
                    ReaderBottomPanel(
                        fraction: value,
                        canGoPrevious: value > 0,
                        canGoNext: value < 1,
                        isBookmarked: value == 0.4,
                        onPrevious: {}, onNext: {}, onScrub: { _ in }, onStep: { _ in },
                        onContents: {}, onSearch: {}, onBookmark: {}, onDisplay: {}
                    )
                    .environment(\.theme, appTheme.tokens)
                    .environment(\.colorScheme, appTheme.colorScheme)
                }
            }
        }
    }
    .background(Color.gray)
}
