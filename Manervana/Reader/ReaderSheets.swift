import SwiftUI
import PDFKit

struct ReaderSearchSheet: View {
    @Environment(\.dismiss) private var dismiss
    let controller: PDFController
    @StateObject private var model = PDFSearchModel()
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List {
                if model.isSearching && model.hits.isEmpty {
                    ProgressView()
                }
                ForEach(model.hits) { hit in
                    Button {
                        controller.jump(to: hit.selection)
                        dismiss()
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(hit.snippet).lineLimit(2)
                            Text("Page \(hit.pageLabel)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always))
            .onSubmit(of: .search) { model.search(query, in: controller.document) }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .onDisappear { model.cancel() }
        }
    }
}
