import Foundation
import ReadiumShared
import ReadiumStreamer

enum ReadiumServiceError: Error {
    case badURL
}

@MainActor
final class ReadiumService {
    static let shared = ReadiumService()

    private let assetRetriever: AssetRetriever
    private let opener: PublicationOpener

    private init() {
        let client = DefaultHTTPClient()
        let retriever = AssetRetriever(httpClient: client)
        assetRetriever = retriever
        opener = PublicationOpener(
            parser: DefaultPublicationParser(
                httpClient: client,
                assetRetriever: retriever,
                pdfFactory: DefaultPDFDocumentFactory()
            ),
            contentProtections: [],
            onCreatePublication: { _, _, services in
                services.setSearchServiceFactory(ContentSearchService.makeFactory())
            }
        )
    }

    func open(_ url: URL) async throws -> Publication {
        guard let fileURL = FileURL(url: url) else { throw ReadiumServiceError.badURL }
        let asset = try await assetRetriever.retrieve(url: fileURL).get()
        return try await opener.open(asset: asset, allowUserInteraction: false, sender: nil).get()
    }
}
