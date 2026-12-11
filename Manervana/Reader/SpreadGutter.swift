import SwiftUI

struct SpreadGutter: View {
    var body: some View {
        GeometryReader { proxy in
            LinearGradient(
                colors: [.clear, Color.black.opacity(0.16), .clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: 120)
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .ignoresSafeArea()
    }
}

struct TrackSize: ViewModifier {
    @Binding var size: CGSize

    func body(content: Content) -> some View {
        content.background {
            GeometryReader { proxy in
                Color.clear
                    .onAppear { size = proxy.size }
                    .onChange(of: proxy.size) { _, newSize in size = newSize }
            }
        }
    }
}

extension View {
    func trackSize(_ size: Binding<CGSize>) -> some View { modifier(TrackSize(size: size)) }
}
