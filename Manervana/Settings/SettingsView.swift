import SwiftUI

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var width: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            width = max(width, x - spacing)
        }
        return CGSize(width: width, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

private struct SettingsChip: View {
    @Environment(\.theme) private var theme
    let title: String
    let selected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(selected ? theme.onAccent : theme.textPrimary)
                .padding(.horizontal, 16)
                .frame(minHeight: 40)
                .background(
                    Capsule().fill(selected ? theme.accent : theme.chipFill)
                )
                .overlay(
                    Capsule().strokeBorder(Color.white.opacity(selected ? 0.0 : 0.18), lineWidth: 0.8)
                )
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct PaperSwatch: View {
    @Environment(\.theme) private var theme
    let colour: PaperColour
    let selected: Bool
    var size: CGFloat = 36
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(colour.color)
                .frame(width: size, height: size)
                .overlay(Circle().strokeBorder(Color.black.opacity(0.55), lineWidth: 1))
                .overlay {
                    if selected {
                        Circle().strokeBorder(theme.accent, lineWidth: 3).padding(-4)
                    }
                }
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(colour.name)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    let format: BookFormat?
    var onImport: (() -> Void)?
    var onRebuildCovers: (() -> Void)?

    @AppStorage("themeID") private var themeID = AppTheme.defaultTheme.rawValue
    @AppStorage("defaultCoverStyle") private var coverRaw = CoverStyle.classic.rawValue
    @AppStorage(PrefKey.paper) private var paperRaw = PaperColour.white.rawValue
    @AppStorage(PrefKey.fontScale) private var fontScale = 1.0
    @AppStorage(PrefKey.margins) private var marginsRaw = PageMargins.normal.rawValue
    @AppStorage(PrefKey.lineSpacing) private var spacingRaw = LineSpacing.normal.rawValue
    @State private var showAbout = false
    @AppStorage(PrefKey.fontFamily) private var fontRaw = ReaderFont.serif.rawValue
    @AppStorage(PrefKey.pageMode) private var modeRaw = PageMode.one.rawValue
    @AppStorage(PrefKey.pageBrightness) private var brightness = 1.0
    @AppStorage(PrefKey.vertical) private var vertical = true

    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private var storedMode: PageMode { PageMode(rawValue: modeRaw) ?? .one }
    private var currentTheme: AppTheme { AppTheme.resolve(themeID) }
    private var currentCover: CoverStyle { CoverStyle(rawValue: coverRaw) ?? .classic }
    private var hasLibrary: Bool { onImport != nil || onRebuildCovers != nil }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                appearanceSection
                readingSection
                if hasLibrary { librarySection }
                aboutSection
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .background(theme.panelSurface.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(28)
        .presentationBackground(theme.panelSurface)
    }

    private var header: some View {
        HStack {
            Text("Settings")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(theme.textPrimary)
            Spacer()
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(theme.icon)
                    .frame(width: 44, height: 44)
                    .glassSurface(tint: theme.panelSurface, opacity: 0.4, radius: 22)
            }
            .accessibilityLabel("Close")
        }
        .padding(.top, 20)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.system(size: 12, weight: .semibold))
                .tracking(0.6)
                .foregroundStyle(theme.textSecondary)
            VStack(alignment: .leading, spacing: 16) {
                content()
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassSurface(tint: theme.cardSurface, opacity: 1, radius: 20)
        }
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(theme.textPrimary)
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12))
            .foregroundStyle(theme.textSecondary)
    }

    // MARK: Appearance

    private var appearanceSection: some View {
        section("Appearance") {
            HStack {
                label("App theme")
                Spacer()
                Text(currentTheme.rawValue).font(.system(size: 13)).foregroundStyle(theme.textSecondary)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 12)], spacing: 12) {
                ForEach(AppTheme.allCases) { option in themeCard(option) }
            }
        }
    }

    private func themeCard(_ option: AppTheme) -> some View {
        let tokens = option.tokens
        let selected = currentTheme == option
        return Button { themeID = option.rawValue } label: {
            VStack(spacing: 0) {
                ZStack(alignment: .bottom) {
                    LinearGradient(colors: [tokens.woodTop, tokens.woodBottom], startPoint: .top, endPoint: .bottom)
                    Rectangle().fill(tokens.ledge).frame(height: 5)
                }
                .frame(height: 44)
                HStack(spacing: 8) {
                    Circle().fill(tokens.accent).frame(width: 10, height: 10)
                    Text(option.rawValue)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(tokens.textPrimary)
                    Spacer(minLength: 0)
                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(tokens.accent)
                    }
                }
                .padding(.horizontal, 10)
                .frame(height: 36)
                .background(tokens.panelSurface)
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(selected ? theme.accent : theme.separator, lineWidth: selected ? 3 : 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(option.rawValue)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: Reading

    private var readingSection: some View {
        section("Reading") {
            label("Page colour")
            HStack(spacing: 0) {
                ForEach(PaperColour.allCases) { colour in
                    PaperSwatch(colour: colour, selected: paperRaw == colour.rawValue) {
                        paperRaw = colour.rawValue
                    }
                    if colour != PaperColour.allCases.last { Spacer(minLength: 0) }
                }
            }

            label("Page brightness")
            HStack(spacing: 10) {
                Image(systemName: "sun.min").foregroundStyle(theme.icon).accessibilityHidden(true)
                Slider(value: $brightness, in: 0.3...1.0)
                    .tint(theme.accent)
                    .accessibilityLabel("Page brightness")
                    .accessibilityValue(Text(brightness, format: .percent.precision(.fractionLength(0))))
                Image(systemName: "sun.max").foregroundStyle(theme.icon).accessibilityHidden(true)
            }

            label("Page layout")
            FlowLayout(spacing: 8) {
                ForEach(PageMode.available(isPad: isPad)) { mode in
                    SettingsChip(title: mode.name, selected: storedMode == mode) { modeRaw = mode.rawValue }
                }
            }
            if storedMode == .scroll {
                Toggle(isOn: $vertical) {
                    Text("Vertical scrolling")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(theme.textPrimary)
                }
                .tint(theme.accent)
                .disabled(format == .epub)
                .opacity(format == .epub ? 0.45 : 1)
            }

            label("Text size")
            HStack(spacing: 12) {
                stepButton("textformat.size.smaller", label: "Smaller text", enabled: fontScale > FontScale.range.lowerBound + 0.001) {
                    fontScale = FontScale.stepped(fontScale, by: -1)
                }
                Text(fontScale, format: .percent.precision(.fractionLength(0)))
                    .font(.system(size: 15, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(theme.textPrimary)
                    .frame(minWidth: 56)
                stepButton("textformat.size.larger", label: "Larger text", enabled: fontScale < FontScale.range.upperBound - 0.001) {
                    fontScale = FontScale.stepped(fontScale, by: 1)
                }
                Spacer(minLength: 0)
            }
            .disabled(format == .pdf)
            .opacity(format == .pdf ? 0.45 : 1)

            label("Font")
            FlowLayout(spacing: 8) {
                ForEach(ReaderFont.allCases) { font in
                    SettingsChip(title: font.name, selected: fontRaw == font.rawValue) { fontRaw = font.rawValue }
                }
            }
            .disabled(format == .pdf)
            .opacity(format == .pdf ? 0.45 : 1)

            label("Margins")
            FlowLayout(spacing: 8) {
                ForEach(PageMargins.allCases) { margin in
                    SettingsChip(title: margin.name, selected: marginsRaw == margin.rawValue) { marginsRaw = margin.rawValue }
                }
            }
            .disabled(format == .pdf)
            .opacity(format == .pdf ? 0.45 : 1)

            label("Line spacing")
            FlowLayout(spacing: 8) {
                ForEach(LineSpacing.allCases) { spacing in
                    SettingsChip(title: spacing.name, selected: spacingRaw == spacing.rawValue) { spacingRaw = spacing.rawValue }
                }
            }
            .disabled(format == .pdf)
            .opacity(format == .pdf ? 0.45 : 1)

            if format == .pdf { caption("PDF pages have a fixed layout. Text size, font, margins and spacing apply to EPUB books.") }
        }
    }

    private func stepButton(_ systemImage: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(theme.textPrimary)
                .frame(width: 48, height: 44)
                .background(Capsule().fill(theme.chipFill))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
        .accessibilityLabel(label)
    }

    // MARK: About

    private var aboutSection: some View {
        section("About") {
            Button { showAbout = true } label: {
                HStack {
                    Image(systemName: "info.circle").frame(width: 24)
                    Text("About & Open Source Licenses").font(.system(size: 14, weight: .semibold))
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(theme.textPrimary)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            HStack {
                label("Version")
                Spacer()
                Text(appVersion).font(.system(size: 13)).foregroundStyle(theme.textSecondary)
            }
        }
        .sheet(isPresented: $showAbout) {
            AboutView().themed()
        }
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    // MARK: Library

    private var librarySection: some View {
        section("Library") {
            label("Default cover")
            caption("Used only for books without original cover art.")
            HStack(spacing: 10) {
                ForEach(CoverStyle.allCases) { style in coverChoice(style) }
            }
            if let onRebuildCovers {
                actionRow("Rebuild book covers", systemImage: "arrow.clockwise", action: onRebuildCovers)
            }
            if let onImport {
                actionRow("Import books", systemImage: "square.and.arrow.down", action: onImport)
            }
            HStack {
                label("Supported formats")
                Spacer()
                Text("EPUB, PDF").font(.system(size: 13)).foregroundStyle(theme.textSecondary)
            }
        }
    }

    private func actionRow(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: systemImage).frame(width: 24)
                Text(title).font(.system(size: 14, weight: .semibold))
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(theme.textPrimary)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func coverChoice(_ style: CoverStyle) -> some View {
        let selected = currentCover == style
        return Button { coverRaw = style.rawValue } label: {
            VStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(style.background)
                    .frame(width: 44, height: 62)
                    .shadow(color: .black.opacity(0.35), radius: 1, x: 0, y: 1.5)
                    .overlay(alignment: .topLeading) {
                        Text("Aa")
                            .font(.system(size: 8, weight: .semibold, design: .serif))
                            .foregroundStyle(style.text)
                            .padding(.leading, 4)
                            .padding(.top, 5)
                    }
                Text(style.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(theme.textPrimary)
            }
            .frame(maxWidth: .infinity, minHeight: 110)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(theme.chipFill))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(selected ? theme.accent : Color.clear, lineWidth: 2.5)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(style.name + " cover")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
