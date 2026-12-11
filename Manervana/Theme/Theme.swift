import SwiftUI

enum AppTheme: String, CaseIterable, Identifiable {
    case darkBlue = "Dark Blue"
    case black = "Black"
    case desert = "Desert"
    case pink = "Pink"
    case lightBlue = "Light Blue"

    var id: String { rawValue }

    static let defaultTheme = AppTheme.darkBlue

    static func resolve(_ id: String) -> AppTheme {
        AppTheme(rawValue: id) ?? defaultTheme
    }

    var colorScheme: ColorScheme {
        switch self {
        case .darkBlue, .black: return .dark
        case .desert, .pink, .lightBlue: return .light
        }
    }

    var tokens: ThemeTokens {
        switch self {
        case .darkBlue:
            return ThemeTokens.make(self, panel: 0x18263C, foreground: 0xEDF3FF, accent: 0xA8C8FF,
                                    woodTop: 0x33496A, woodBottom: 0x26385A, ledge: 0x71829C, rail: 0x22334D)
        case .black:
            return ThemeTokens.make(self, panel: 0x1B1B1D, foreground: 0xF2F2F3, accent: 0xD0D1D5,
                                    woodTop: 0x3A3A3E, woodBottom: 0x2A2A2D, ledge: 0x5E5F64, rail: 0x18181A)
        case .desert:
            return ThemeTokens.make(self, panel: 0xF5DCC6, foreground: 0x39281D, accent: 0x76452D,
                                    woodTop: 0xC79058, woodBottom: 0xB07B45, ledge: 0xE3C8A2, rail: 0x8E6137)
        case .pink:
            return ThemeTokens.make(self, panel: 0xF7E1E7, foreground: 0x3E2530, accent: 0x8B3657,
                                    woodTop: 0xE8C9C7, woodBottom: 0xDBB8B8, ledge: 0xF6E3E1, rail: 0xC9A5A4)
        case .lightBlue:
            return ThemeTokens.make(self, panel: 0xE2EFF8, foreground: 0x203449, accent: 0x285D85,
                                    woodTop: 0xB4CDDF, woodBottom: 0xA0BCD1, ledge: 0xDCEAF4, rail: 0x8DAABF)
        }
    }
}

struct ThemeTokens: Equatable {
    let theme: AppTheme
    let colorScheme: ColorScheme
    let appBackground: Color
    let readerForeground: Color
    let panelSurface: Color
    let textPrimary: Color
    let textSecondary: Color
    let icon: Color
    let accent: Color
    let onAccent: Color
    let track: Color
    let separator: Color
    let shadow: Color
    let woodAsset: String
    let woodFallback: Color
    let woodTop: Color
    let woodBottom: Color
    let ledge: Color
    let rail: Color
    let cardSurface: Color
    let chipFill: Color

    static func make(
        _ theme: AppTheme,
        panel: UInt32,
        foreground: UInt32,
        accent: UInt32,
        woodTop: UInt32,
        woodBottom: UInt32,
        ledge: UInt32,
        rail: UInt32
    ) -> ThemeTokens {
        let fg = Color(hex: foreground)
        let panelColor = Color(hex: panel)
        return ThemeTokens(
            theme: theme,
            colorScheme: theme.colorScheme,
            appBackground: Color(hex: woodTop),
            readerForeground: fg,
            panelSurface: panelColor,
            textPrimary: fg,
            textSecondary: fg.opacity(0.78),
            icon: fg,
            accent: Color(hex: accent),
            onAccent: panelColor,
            track: fg.opacity(0.22),
            separator: fg.opacity(0.15),
            shadow: Color.black.opacity(0.2),
            woodAsset: "wood-" + theme.rawValue.lowercased().replacingOccurrences(of: " ", with: "-"),
            woodFallback: Color(hex: woodTop),
            woodTop: Color(hex: woodTop),
            woodBottom: Color(hex: woodBottom),
            ledge: Color(hex: ledge),
            rail: Color(hex: rail),
            cardSurface: fg.opacity(0.07),
            chipFill: fg.opacity(0.10)
        )
    }
}

private struct ThemeTokensKey: EnvironmentKey {
    static let defaultValue = AppTheme.defaultTheme.tokens
}

extension EnvironmentValues {
    var theme: ThemeTokens {
        get { self[ThemeTokensKey.self] }
        set { self[ThemeTokensKey.self] = newValue }
    }
}

struct Themed: ViewModifier {
    @AppStorage("themeID") private var themeID = AppTheme.defaultTheme.rawValue

    func body(content: Content) -> some View {
        let theme = AppTheme.resolve(themeID)
        content
            .environment(\.theme, theme.tokens)
            .preferredColorScheme(theme.colorScheme)
    }
}

extension View {
    func themed() -> some View { modifier(Themed()) }
}

struct WoodBackground: View {
    @Environment(\.theme) private var theme

    var body: some View {
        ZStack {
            LinearGradient(colors: [theme.woodTop, theme.woodBottom], startPoint: .top, endPoint: .bottom)
            if UIImage(named: theme.woodAsset) != nil {
                GeometryReader { proxy in
                    Image(theme.woodAsset)
                        .resizable()
                        .scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                        .blendMode(.softLight)
                        .opacity(0.92)
                }
            }
        }
        .compositingGroup()
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}
