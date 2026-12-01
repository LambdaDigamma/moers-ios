//
//  APINewsService.swift
//  moers festival
//

import FestivalAPI
import Foundation

/// Loads the news tab from the festival API.
final class APINewsService: NewsService {

    private let api: FestivalAPI

    init(api: FestivalAPI) {
        self.api = api
    }

    func feed(revalidating: Bool) async throws -> NewsFeed {
        NewsFeed(try await api.client(revalidating: revalidating).festival_v2_news_feed().ok.body.json.data)
    }

    func article(id: NewsItem.ID) async throws -> NewsArticle {
        NewsArticle(try await api.client.festival_v2_news_show(path: .init(post: id)).ok.body.json.data)
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}

// MARK: - Mapping

nonisolated extension NewsFeed {

    init(_ feed: Components.Schemas.NewsFeed) {
        self.init(sections: feed.sections.map(NewsSection.init))
    }

}

nonisolated extension NewsSection {

    init(_ section: Components.Schemas.NewsSection) {
        let layout: Layout = switch section.layout {
            case .hero: .hero
            case .videos: .videos
            case .list: .list
            case .grid: .grid
        }
        self.init(
            id: section.id,
            layout: layout,
            title: section.title,
            items: section.items.map(NewsItem.init),
            link: section.link.flatMap(ContentLink.init)
        )
    }

}

nonisolated extension NewsItem {

    init(_ item: Components.Schemas.NewsItem) {
        let kind: Kind = switch item.kind {
            case .article: .article
            case .video: .video
            case .instagram: .instagram
        }
        self.init(
            id: item.id,
            kind: kind,
            title: item.title,
            summary: item.summary,
            publishedAt: item.publishedAt,
            image: item.image.flatMap(ContentImage.init),
            video: item.video.flatMap(ContentVideo.init),
            url: URL(string: item.url)
        )
    }

}

nonisolated extension NewsArticle {

    init(_ article: Components.Schemas.NewsArticle) {
        self.init(item: NewsItem(article.item), blocks: article.blocks.compactMap(ContentBlock.init))
    }

}
