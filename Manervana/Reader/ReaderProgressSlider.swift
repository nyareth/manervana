import SwiftUI

struct ReaderProgressSlider: View {
    @Environment(\.theme) private var theme
    let fraction: Double
    var onScrub: (Double) -> Void
    var onStep: (Int) -> Void

    @State private var dragFraction: Double?

    var body: some View {
        GeometryReader { geo in
            let inner = max(geo.size.width - 20, 1)
            let f = min(max(dragFraction ?? fraction, 0), 1)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(theme.track)
                    .frame(height: 4)
                    .padding(.horizontal, 10)
                Capsule()
                    .fill(theme.accent)
                    .frame(width: inner * f, height: 4)
                    .offset(x: 10)
                Circle()
                    .fill(theme.accent)
                    .frame(width: 20, height: 20)
                    .overlay(Circle().strokeBorder(theme.panelSurface, lineWidth: 2))
                    .shadow(color: theme.shadow, radius: 2, x: 0, y: 1)
                    .offset(x: inner * f)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let next = min(max((value.location.x - 10) / inner, 0), 1)
                        dragFraction = next
                        onScrub(next)
                    }
                    .onEnded { _ in dragFraction = nil }
            )
        }
        .frame(height: 44)
        .accessibilityElement()
        .accessibilityLabel("Reading progress")
        .accessibilityValue(Text(fraction, format: .percent.precision(.fractionLength(0))))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: onStep(1)
            case .decrement: onStep(-1)
            @unknown default: break
            }
        }
    }
}
