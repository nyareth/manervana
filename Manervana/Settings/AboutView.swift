import SwiftUI

struct OpenSourceNotice: Identifiable {
    let id = UUID()
    let name: String
    let license: String
    let url: String
    let purpose: String

    static let all: [OpenSourceNotice] = [
        OpenSourceNotice(name: "Readium Swift Toolkit", license: "BSD 3-Clause",
                         url: "https://github.com/readium/swift-toolkit", purpose: "EPUB parsing and rendering"),
        OpenSourceNotice(name: "GCDWebServer", license: "BSD 3-Clause",
                         url: "https://github.com/swisspol/GCDWebServer", purpose: "Local web server used by Readium"),
        OpenSourceNotice(name: "CryptoSwift", license: "Attribution license (zlib-style)",
                         url: "https://github.com/krzyzanowskim/CryptoSwift", purpose: "Cryptography helpers used by Readium"),
        OpenSourceNotice(name: "Zip", license: "MIT",
                         url: "https://github.com/marmelroy/Zip", purpose: "Archive reading used by Readium"),
        OpenSourceNotice(name: "DifferenceKit", license: "MIT",
                         url: "https://github.com/ra1028/DifferenceKit", purpose: "Collection diffing used by Readium"),
        OpenSourceNotice(name: "SwiftSoup", license: "MIT",
                         url: "https://github.com/scinfu/SwiftSoup", purpose: "HTML parsing used by Readium")
    ]
}

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 10) {
                        ManervanaLogo()
                            .frame(width: 96)
                        Text("Manervana")
                            .font(.system(size: 28, weight: .bold, design: .serif))
                            .foregroundStyle(theme.textPrimary)
                        Text("A private EPUB and PDF reader. Your books stay on your device. Manervana has no accounts, no analytics and no network access.")
                            .font(.system(size: 14))
                            .foregroundStyle(theme.textSecondary)
                    }

                    Text("OPEN SOURCE LICENSES")
                        .font(.system(size: 12, weight: .semibold))
                        .tracking(0.6)
                        .foregroundStyle(theme.textSecondary)

                    Text("Manervana is built with the following open source software. Each project is distributed under the license shown. The full license text is available at the project address.")
                        .font(.system(size: 13))
                        .foregroundStyle(theme.textSecondary)

                    ForEach(OpenSourceNotice.all) { notice in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(notice.name)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(theme.textPrimary)
                            Text(notice.purpose)
                                .font(.system(size: 13))
                                .foregroundStyle(theme.textSecondary)
                            Text(notice.license)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(theme.accent)
                            if let link = URL(string: notice.url) {
                                Link(notice.url, destination: link)
                                    .font(.system(size: 12))
                                    .frame(minHeight: 44, alignment: .leading)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassSurface(tint: theme.cardSurface, opacity: 1, radius: 16)
                    }
                }
                .padding(20)
            }
            .background(theme.panelSurface.ignoresSafeArea())
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}
