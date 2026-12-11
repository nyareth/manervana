import SwiftUI
import SwiftData

@main
struct ManervanaApp: App {
    @State private var incomingURLs: [URL] = []
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                BookshelfView(incomingURLs: $incomingURLs)
                    .themed()
                    .onOpenURL { url in incomingURLs.append(url) }

                if showSplash {
                    SplashView {
                        withAnimation(.easeOut(duration: 0.35)) { showSplash = false }
                    }
                    .transition(.opacity)
                    .zIndex(1)
                }
            }
        }
        .modelContainer(for: [Book.self, Highlight.self])
    }
}
