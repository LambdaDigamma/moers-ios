//
//  NewsService.swift
//  moers festival
//

import Foundation
import FactoryKit

/// Loads the content of the news tab.
protocol NewsService {

    /// A page of blocks. Nil when there is no published page: the editors assigned none to the
    /// news tab, or the page was withdrawn. `revalidating` asks the server whether a cached copy is current.
    func page(_ source: NewsPageSource, revalidating: Bool) async throws -> NewsPage?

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

/// Keeps the last loaded page of the news tab on disk, so the tab has content at once and without a connection.
nonisolated struct NewsFeedCache: Sendable {

    var fileURL: URL = URL.cachesDirectory.appending(path: "news-page.json")

    /// Nil when nothing was saved yet or the file is from an incompatible app version.
    @concurrent
    func load() async -> NewsPage? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(NewsPage.self, from: data)
    }

    /// Saves the page, or forgets the saved one when there is no page any more. A page that
    /// cannot be written is simply not available offline next time.
    @concurrent
    func save(_ page: NewsPage?) async {
        guard let page else {
            try? FileManager.default.removeItem(at: fileURL)
            return
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try? encoder.encode(page).write(to: fileURL, options: .atomic)
    }

}
