import SwiftUI

struct GlassSurface: ViewModifier {
    let tint: Color
    var tintOpacity: Double = 0.5
    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular.tint(tint.opacity(tintOpacity)), in: shape)
        } else {
            frosted(content, shape)
        }
        #else
        frosted(content, shape)
        #endif
    }

    private func frosted(_ content: Content, _ shape: RoundedRectangle) -> some View {
        content.background {
            shape
                .fill(.ultraThinMaterial)
                .overlay(shape.fill(tint.opacity(tintOpacity)))
                .overlay(
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.55), Color.white.opacity(0.08), Color.white.opacity(0.28)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
                )
                .shadow(color: .black.opacity(0.18), radius: 10, x: 0, y: 4)
        }
    }
}

struct GlassBar: View {
    let tint: Color
    var tintOpacity: Double = 0.84
    var edge: VerticalEdge = .top

    var body: some View {
        Rectangle()
            .fill(.ultraThinMaterial)
            .overlay(tint.opacity(tintOpacity))
            .overlay(alignment: edge == .top ? .bottom : .top) {
                Rectangle().fill(Color.white.opacity(0.22)).frame(height: 0.6)
            }
            .shadow(color: .black.opacity(0.2), radius: 6, x: 0, y: edge == .top ? 2 : -2)
            .ignoresSafeArea(edges: edge == .top ? .top : .bottom)
    }
}

extension View {
    func glassSurface(tint: Color, opacity: Double = 0.5, radius: CGFloat = 16) -> some View {
        modifier(GlassSurface(tint: tint, tintOpacity: opacity, cornerRadius: radius))
    }
}
