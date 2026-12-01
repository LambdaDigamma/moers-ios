//
//  NewsService.swift
//  moers festival
//

import Foundation
import FactoryKit

/// Loads the content of the news tab.
protocol NewsService {

    /// The sectioned feed. `revalidating` asks the server whether a cached copy is current.
    func feed(revalidating: Bool) async throws -> NewsFeed

    /// One item with its body.
    func article(id: NewsItem.ID) async throws -> NewsArticle

}

extension Container {

    @MainActor
    var newsService: Factory<any NewsService> {
        self {
            #if DEBUG
            if SampleNewsService.isRequested { return SampleNewsService() }
            #endif
            return APINewsService(api: Container.shared.festivalAPI())
        }
        .cached
    }

    @MainActor
    var newsFeedCache: Factory<NewsFeedCache> {
        self { NewsFeedCache() }
    }

}

/// Keeps the last loaded feed on disk, so the tab has content at once and without a connection.
nonisolated struct NewsFeedCache: Sendable {

    var fileURL: URL = URL.cachesDirectory.appending(path: "news-feed.json")

    /// Nil when nothing was saved yet or the file is from an incompatible app version.
    @concurrent
    func load() async -> NewsFeed? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(NewsFeed.self, from: data)
    }

    /// A feed that cannot be written is simply not available offline next time.
    @concurrent
    func save(_ feed: NewsFeed) async {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try? encoder.encode(feed).write(to: fileURL, options: .atomic)
    }

}
