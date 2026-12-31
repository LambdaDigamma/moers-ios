import AppIntents
import CoreTransferable
import FeedKit
import Foundation
import UniformTypeIdentifiers

struct LocalNewsEntity: AppEntity {
    static let defaultQuery = LocalNewsQuery()
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "News Article"

    var id: String { link.absoluteString }

    @Property(title: "Headline", description: "Title of the local news article.") var headline: String
    @Property(title: "Publisher", description: "Source named in the news feed.") var publisher: String?
    @Property(title: "Publication Date", description: "Date and time the article was published.") var published: Date?
    @Property(title: "Article URL", description: "Link to the original article.") var link: URL

    init?(_ item: RSSFeedItem) {
        guard let link = item.link.flatMap(URL.init(string:)), link.isCityWebLink,
              let title = item.title?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty else { return nil }
        self.headline = title
        self.publisher = item.source?.text
        self.published = item.pubDate
        self.link = link
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(headline)", subtitle: "\(publisher ?? "")", image: .init(systemName: "newspaper"))
    }
}

extension LocalNewsEntity: Transferable {
    nonisolated static var transferRepresentation: some TransferRepresentation {
        // A URL proxy can export a pasteboard archive that Shortcuts cannot use as a URL.
        DataRepresentation(exportedContentType: .url) { (article: Self) in article.link.dataRepresentation }
        ProxyRepresentation { (article: Self) in "\(article.headline)\n\(article.link.absoluteString)" }
    }
}
