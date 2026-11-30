//
//  NewsService.swift
//  moers festival
//

import Foundation
import Core
import FactoryKit
import ModernNetworking

/// Loads the content of the news tab.
protocol NewsService {

    /// The sectioned feed.
    func feed(cacheMode: CacheMode) async throws -> NewsFeed

    /// One item with its body.
    func article(id: NewsItem.ID, cacheMode: CacheMode) async throws -> NewsArticle

}

extension Container {

    @MainActor
    var newsService: Factory<any NewsService> {
        self {
            #if DEBUG
            if SampleNewsService.isRequested { return SampleNewsService() }
            #endif
            return RemoteNewsService(client: Container.shared.httpClient())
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

    @concurrent
    func load() async -> NewsFeed? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? NewsFeed.decoder.decode(NewsFeed.self, from: data)
    }

    @concurrent
    func save(_ feed: NewsFeed) async {
        try? NewsFeed.encoder.encode(feed).write(to: fileURL, options: .atomic)
    }

}
