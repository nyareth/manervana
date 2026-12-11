import SwiftUI
import UIKit

private struct Region: Shape {
    let rect: CGRect

    func path(in _: CGRect) -> Path { Path(rect) }
}

private enum MarkSegment {
    case leg1, arch1, stem, arch2, leg2

    var points: [CGPoint] {
        switch self {
        case .leg1: return [CGPoint(x: 28, y: 154), CGPoint(x: 28, y: 84)]
        case .stem: return [CGPoint(x: 140, y: 84), CGPoint(x: 140, y: 126)]
        case .leg2: return [CGPoint(x: 252, y: 84), CGPoint(x: 252, y: 154)]
        case .arch1: return Self.arch(centreX: 84)
        case .arch2: return Self.arch(centreX: 196)
        }
    }

    private static func arch(centreX: CGFloat) -> [CGPoint] {
        (0...90).map { index in
            let angle = Double.pi + Double(index) / 90.0 * Double.pi
            return CGPoint(x: centreX + 56 * CGFloat(cos(angle)), y: 84 + 56 * CGFloat(sin(angle)))
        }
    }
}

private struct SegmentPath: Shape {
    let segment: MarkSegment

    func path(in _: CGRect) -> Path {
        var path = Path()
        let points = segment.points
        guard let first = points.first else { return path }
        path.move(to: first)
        for point in points.dropFirst() { path.addLine(to: point) }
        return path
    }
}

private struct AnimatedMark: View {
    let dot: CGFloat
    let leg1: CGFloat
    let arch1: CGFloat
    let stem: CGFloat
    let arch2: CGFloat
    let leg2: CGFloat

    private let orange = Color(hex: 0xF24E1E)
    private let purple = Color(hex: 0xA259FF)
    private let blue = Color(hex: 0x1ABCFE)
    private let coral = Color(hex: 0xFF7262)
    private let green = Color(hex: 0x0ACF83)
    private let flat = StrokeStyle(lineWidth: 56, lineCap: .butt, lineJoin: .round)
    private let round = StrokeStyle(lineWidth: 56, lineCap: .round, lineJoin: .round)

    var body: some View {
        ZStack(alignment: .topLeading) {
            Circle()
                .fill(orange)
                .frame(width: 56, height: 56)
                .scaleEffect(dot)
                .offset(x: 0, y: 126)

            segment(.leg1, progress: leg1, color: orange, style: round, visible: CGRect(x: 0, y: 84, width: 280, height: 98))
            segment(.arch1, progress: arch1, color: purple, style: flat, visible: CGRect(x: 0, y: 0, width: 140, height: 182))
            segment(.stem, progress: stem, color: blue, style: round, visible: CGRect(x: 0, y: 84, width: 280, height: 98))
            segment(.arch2, progress: arch2, color: coral, style: flat, visible: CGRect(x: 140, y: 0, width: 140, height: 182))
            segment(.leg2, progress: leg2, color: green, style: round, visible: CGRect(x: 0, y: 84, width: 280, height: 98))
        }
        .frame(width: 280, height: 182, alignment: .topLeading)
    }

    private func segment(_ segment: MarkSegment, progress: CGFloat, color: Color, style: StrokeStyle, visible: CGRect) -> some View {
        SegmentPath(segment: segment)
            .trim(from: 0, to: progress)
            .stroke(color, style: style)
            .frame(width: 280, height: 182)
            .mask(Region(rect: visible))
            .opacity(progress > 0 ? 1 : 0)
    }
}

struct SplashView: View {
    var onFinished: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dot: CGFloat = 0
    @State private var leg1: CGFloat = 0
    @State private var arch1: CGFloat = 0
    @State private var stem: CGFloat = 0
    @State private var arch2: CGFloat = 0
    @State private var leg2: CGFloat = 0
    @State private var finished = false

    private var systemScheme: ColorScheme {
        let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
        return scene?.screen.traitCollection.userInterfaceStyle == .dark ? .dark : .light
    }

    var body: some View {
        ZStack {
            Color("LaunchBackground")
            Image("LaunchLogo")
                .overlay(alignment: .topLeading) {
                    AnimatedMark(dot: dot, leg1: leg1, arch1: arch1, stem: stem, arch2: arch2, leg2: leg2)
                        .scaleEffect(150.0 / 280.0, anchor: .topLeading)
                        .frame(width: 150, height: 97.5, alignment: .topLeading)
                        .offset(x: 40.5, y: 20)
                }
        }
        .ignoresSafeArea()
        .environment(\.colorScheme, systemScheme)
        .contentShape(Rectangle())
        .onTapGesture(perform: finish)
        .onAppear(perform: start)
        .accessibilityHidden(true)
    }

    private func start() {
        if reduceMotion {
            dot = 1; leg1 = 1; arch1 = 1; stem = 1; arch2 = 1; leg2 = 1
            schedule(after: 0.6)
            return
        }
        withAnimation(.spring(response: 0.32, dampingFraction: 0.72).delay(0.08)) { dot = 1 }
        withAnimation(.easeInOut(duration: 0.22).delay(0.40)) { leg1 = 1 }
        withAnimation(.easeInOut(duration: 0.42).delay(0.62)) { arch1 = 1 }
        withAnimation(.easeInOut(duration: 0.16).delay(1.04)) { stem = 1 }
        withAnimation(.easeInOut(duration: 0.42).delay(1.20)) { arch2 = 1 }
        withAnimation(.easeInOut(duration: 0.24).delay(1.62)) { leg2 = 1 }
        schedule(after: 2.25)
    }

    private func schedule(after seconds: Double) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { finish() }
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        onFinished()
    }
}
