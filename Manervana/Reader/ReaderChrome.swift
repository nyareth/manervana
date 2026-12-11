import SwiftUI

struct ReaderChrome: View {
    let title: String
    let isFavorite: Bool
    let fraction: Double
    let canGoPrevious: Bool
    let canGoNext: Bool
    let isBookmarked: Bool
    let visible: Bool
    var onBack: () -> Void
    var onToggleFavorite: () -> Void
    var onPrevious: () -> Void
    var onNext: () -> Void
    var onScrub: (Double) -> Void
    var onStep: (Int) -> Void
    var onContents: () -> Void
    var onSearch: () -> Void
    var onBookmark: () -> Void
    var onDisplay: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ReaderTopBar(
                title: title,
                isFavorite: isFavorite,
                onBack: onBack,
                onToggleFavorite: onToggleFavorite
            )
            Spacer(minLength: 0)
            ReaderBottomPanel(
                fraction: fraction,
                canGoPrevious: canGoPrevious,
                canGoNext: canGoNext,
                isBookmarked: isBookmarked,
                onPrevious: onPrevious,
                onNext: onNext,
                onScrub: onScrub,
                onStep: onStep,
                onContents: onContents,
                onSearch: onSearch,
                onBookmark: onBookmark,
                onDisplay: onDisplay
            )
        }
        .opacity(visible ? 1 : 0)
        .allowsHitTesting(visible)
        .accessibilityHidden(!visible)
    }
}
