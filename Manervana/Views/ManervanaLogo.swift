import SwiftUI

private struct LogoPart: Shape {
    let index: Int

    func path(in rect: CGRect) -> Path {
        let base: Path
        switch index {
        case 0:
            base = Path { p in
                p.move(to: CGPoint(x: 0, y: 84))
                p.addCurve(to: CGPoint(x: 13.5138, y: 38.3087), control1: CGPoint(x: 0, y: 67.7845), control2: CGPoint(x: 4.69346, y: 51.9155))
                p.addCurve(to: CGPoint(x: 49.7071, y: 7.31889), control1: CGPoint(x: 22.3342, y: 24.7019), control2: CGPoint(x: 34.9044, y: 13.9389))
                p.addCurve(to: CGPoint(x: 96.9345, y: 1.00186), control1: CGPoint(x: 64.5099, y: 0.698914), control2: CGPoint(x: 80.9123, y: -1.49504))
                p.addCurve(to: CGPoint(x: 140, y: 21.3901), control1: CGPoint(x: 112.957, y: 3.49876), control2: CGPoint(x: 127.914, y: 10.5798))
                p.addLine(to: CGPoint(x: 140, y: 84))
                p.addLine(to: CGPoint(x: 112, y: 84))
                p.addCurve(to: CGPoint(x: 103.799, y: 64.2011), control1: CGPoint(x: 112, y: 76.574), control2: CGPoint(x: 109.05, y: 69.4521))
                p.addCurve(to: CGPoint(x: 84, y: 56), control1: CGPoint(x: 98.548, y: 58.95), control2: CGPoint(x: 91.4261, y: 56))
                p.addCurve(to: CGPoint(x: 64.201, y: 64.2011), control1: CGPoint(x: 76.5739, y: 56), control2: CGPoint(x: 69.452, y: 58.95))
                p.addCurve(to: CGPoint(x: 56, y: 84), control1: CGPoint(x: 58.95, y: 69.4521), control2: CGPoint(x: 56, y: 76.574))
                p.addLine(to: CGPoint(x: 0, y: 84))
                p.closeSubpath()
            }
        case 1:
            base = Path { p in
                p.move(to: CGPoint(x: 280, y: 84))
                p.addCurve(to: CGPoint(x: 266.486, y: 38.3087), control1: CGPoint(x: 280, y: 67.7845), control2: CGPoint(x: 275.307, y: 51.9155))
                p.addCurve(to: CGPoint(x: 230.293, y: 7.31889), control1: CGPoint(x: 257.666, y: 24.7019), control2: CGPoint(x: 245.096, y: 13.9389))
                p.addCurve(to: CGPoint(x: 183.066, y: 1.00186), control1: CGPoint(x: 215.49, y: 0.698914), control2: CGPoint(x: 199.088, y: -1.49504))
                p.addCurve(to: CGPoint(x: 140, y: 21.3901), control1: CGPoint(x: 167.043, y: 3.49876), control2: CGPoint(x: 152.086, y: 10.5798))
                p.addLine(to: CGPoint(x: 140, y: 84))
                p.addLine(to: CGPoint(x: 168, y: 84))
                p.addCurve(to: CGPoint(x: 176.201, y: 64.2011), control1: CGPoint(x: 168, y: 76.574), control2: CGPoint(x: 170.95, y: 69.4521))
                p.addCurve(to: CGPoint(x: 196, y: 56), control1: CGPoint(x: 181.452, y: 58.95), control2: CGPoint(x: 188.574, y: 56))
                p.addCurve(to: CGPoint(x: 215.799, y: 64.2011), control1: CGPoint(x: 203.426, y: 56), control2: CGPoint(x: 210.548, y: 58.95))
                p.addCurve(to: CGPoint(x: 224, y: 84), control1: CGPoint(x: 221.05, y: 69.4521), control2: CGPoint(x: 224, y: 76.574))
                p.addLine(to: CGPoint(x: 280, y: 84))
                p.closeSubpath()
            }
        case 2:
            base = Path { p in
                p.move(to: CGPoint(x: 0, y: 84))
                p.addLine(to: CGPoint(x: 56, y: 84))
                p.addLine(to: CGPoint(x: 56, y: 154))
                p.addCurve(to: CGPoint(x: 47.799, y: 173.799), control1: CGPoint(x: 56, y: 161.426), control2: CGPoint(x: 53.05, y: 168.548))
                p.addCurve(to: CGPoint(x: 28, y: 182), control1: CGPoint(x: 42.548, y: 179.05), control2: CGPoint(x: 35.4261, y: 182))
                p.addCurve(to: CGPoint(x: 8.20101, y: 173.799), control1: CGPoint(x: 20.5739, y: 182), control2: CGPoint(x: 13.452, y: 179.05))
                p.addCurve(to: CGPoint(x: 0, y: 154), control1: CGPoint(x: 2.94999, y: 168.548), control2: CGPoint(x: 0, y: 161.426))
                p.addLine(to: CGPoint(x: 0, y: 84))
                p.closeSubpath()
            }
        case 3:
            base = Path { p in
                p.move(to: CGPoint(x: 112, y: 84))
                p.addLine(to: CGPoint(x: 168, y: 84))
                p.addLine(to: CGPoint(x: 168, y: 126))
                p.addCurve(to: CGPoint(x: 159.799, y: 145.799), control1: CGPoint(x: 168, y: 133.426), control2: CGPoint(x: 165.05, y: 140.548))
                p.addCurve(to: CGPoint(x: 140, y: 154), control1: CGPoint(x: 154.548, y: 151.05), control2: CGPoint(x: 147.426, y: 154))
                p.addCurve(to: CGPoint(x: 120.201, y: 145.799), control1: CGPoint(x: 132.574, y: 154), control2: CGPoint(x: 125.452, y: 151.05))
                p.addCurve(to: CGPoint(x: 112, y: 126), control1: CGPoint(x: 114.95, y: 140.548), control2: CGPoint(x: 112, y: 133.426))
                p.addLine(to: CGPoint(x: 112, y: 84))
                p.closeSubpath()
            }
        case 4:
            base = Path { p in
                p.move(to: CGPoint(x: 224, y: 84))
                p.addLine(to: CGPoint(x: 280, y: 84))
                p.addLine(to: CGPoint(x: 280, y: 154))
                p.addCurve(to: CGPoint(x: 271.799, y: 173.799), control1: CGPoint(x: 280, y: 161.426), control2: CGPoint(x: 277.05, y: 168.548))
                p.addCurve(to: CGPoint(x: 252, y: 182), control1: CGPoint(x: 266.548, y: 179.05), control2: CGPoint(x: 259.426, y: 182))
                p.addCurve(to: CGPoint(x: 232.201, y: 173.799), control1: CGPoint(x: 244.574, y: 182), control2: CGPoint(x: 237.452, y: 179.05))
                p.addCurve(to: CGPoint(x: 224, y: 154), control1: CGPoint(x: 226.95, y: 168.548), control2: CGPoint(x: 224, y: 161.426))
                p.addLine(to: CGPoint(x: 224, y: 84))
                p.closeSubpath()
            }
        default:
            base = Path()
        }
        let scale = min(rect.width / 280, rect.height / 182)
        let offsetX = rect.minX + (rect.width - 280 * scale) / 2
        let offsetY = rect.minY + (rect.height - 182 * scale) / 2
        return base.applying(
            CGAffineTransform(scaleX: scale, y: scale).concatenating(CGAffineTransform(translationX: offsetX, y: offsetY))
        )
    }
}

struct ManervanaLogo: View {
    private let colours: [Color] = [
        Color(hex: 0xA259FF),
        Color(hex: 0xFF7262),
        Color(hex: 0xF24E1E),
        Color(hex: 0x1ABCFE),
        Color(hex: 0x0ACF83)
    ]

    var body: some View {
        ZStack {
            ForEach(0..<5, id: \.self) { index in
                LogoPart(index: index).fill(colours[index])
            }
        }
        .aspectRatio(280.0 / 182.0, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Manervana logo")
    }
}
