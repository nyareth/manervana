import SwiftUI

enum PrefKey {
    static let paper = "paperColour"
    static let fontScale = "readerFontScale"
    static let margins = "readerMargins"
    static let lineSpacing = "readerLineSpacing"
    static let fontFamily = "readerFontFamily"
    static let pageMode = "pageMode"
    static let pageBrightness = "pageBrightness"
    static let vertical = "verticalScroll"
}

enum PaperColour: String, CaseIterable, Identifiable {
    case white, cream, pink, sand, sky, slate, night

    var id: String { rawValue }

    var hex: UInt32 {
        switch self {
        case .white: return 0xFFFFFF
        case .cream: return 0xFBF0D9
        case .pink: return 0xF8DCE5
        case .sand: return 0xE3C896
        case .sky: return 0xD9E7F5
        case .slate: return 0x606A7B
        case .night: return 0x1E1E1E
        }
    }

    var isDark: Bool { self == .slate || self == .night }
    var textHex: UInt32 { isDark ? 0xEDEDED : 0x222222 }
    var color: Color { Color(hex: hex) }
    var name: String { rawValue.capitalized }
    var cssHex: String { String(format: "#%06X", hex) }
    var textCSSHex: String { String(format: "#%06X", textHex) }
}

enum FontScale {
    static let range: ClosedRange<Double> = 0.7...2.0
    static let step = 0.1

    static func clamp(_ value: Double) -> Double {
        min(max(value, range.lowerBound), range.upperBound)
    }

    static func stepped(_ value: Double, by direction: Int) -> Double {
        let next = (value * 10).rounded() / 10 + Double(direction) * step
        return clamp((next * 10).rounded() / 10)
    }
}

enum PageMargins: String, CaseIterable, Identifiable {
    case narrow, normal, wide

    var id: String { rawValue }
    var name: String { rawValue.capitalized }

    var factor: Double {
        switch self {
        case .narrow: return 0.6
        case .normal: return 1.0
        case .wide: return 1.6
        }
    }
}

enum LineSpacing: String, CaseIterable, Identifiable {
    case compact, normal, relaxed

    var id: String { rawValue }

    var name: String {
        switch self {
        case .compact: return "Compact"
        case .normal: return "Normal"
        case .relaxed: return "Relaxed"
        }
    }

    var lineHeight: Double? {
        switch self {
        case .compact: return 1.25
        case .normal: return nil
        case .relaxed: return 1.8
        }
    }
}

enum ReaderFont: String, CaseIterable, Identifiable {
    case serif, sans

    var id: String { rawValue }
    var name: String { self == .serif ? "Serif" : "Sans" }
}

enum PageMode: String, CaseIterable, Identifiable {
    case scroll, one, two

    var id: String { rawValue }

    var name: String {
        switch self {
        case .scroll: return "Scroll"
        case .one: return "One page"
        case .two: return "Two pages"
        }
    }

    static func available(isPad: Bool) -> [PageMode] {
        isPad ? [.scroll, .one, .two] : [.scroll, .one]
    }

    func effective(isPad: Bool, size: CGSize) -> PageMode {
        guard self == .two else { return self }
        return isPad && size.width > size.height ? .two : .one
    }
}

struct PaperTint: ViewModifier {
    let paper: PaperColour

    func body(content: Content) -> some View {
        content
            .overlay {
                ZStack {
                    if paper.isDark {
                        Color.white.blendMode(.difference)
                        paper.color.blendMode(.plusLighter)
                    } else if paper != .white {
                        paper.color.blendMode(.multiply)
                    }
                }
                .allowsHitTesting(false)
                .ignoresSafeArea()
            }
            .compositingGroup()
    }
}

extension View {
    func paperTint(_ paper: PaperColour) -> some View { modifier(PaperTint(paper: paper)) }
}

struct PageBrightness: ViewModifier {
    let brightness: Double

    func body(content: Content) -> some View {
        content.overlay {
            Color.black
                .opacity(1 - min(max(brightness, 0.3), 1.0))
                .allowsHitTesting(false)
                .ignoresSafeArea()
        }
    }
}

extension View {
    func pageBrightness(_ brightness: Double) -> some View { modifier(PageBrightness(brightness: brightness)) }
}
