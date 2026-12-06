//
//  APINewsService.swift
//  moers festival
//

import FestivalAPI
import Foundation

/// Loads the pages of the news tab and its items from the festival API.
final class APINewsService: NewsService {

    private let api: FestivalAPI

    init(api: FestivalAPI) {
        self.api = api
    }

    func page(_ source: NewsPageSource, revalidating: Bool) async throws -> NewsPage? {
        let client = api.client(revalidating: revalidating)
        switch source {
            case .newsScreen:
                switch try await client.festival_v2_screens_news() {
                    case .notFound: return nil
                    case let output: return NewsPage(try output.ok.body.json.data)
                }
            case .page(let id):
                switch try await client.festival_v2_pages_show(path: .init(page: id)) {
                    case .notFound: return nil
                    case let output: return NewsPage(try output.ok.body.json.data)
                }
        }
    }

    func article(id: NewsItem.ID) async throws -> NewsArticle {
        NewsArticle(try await api.client.festival_v2_news_show(path: .init(post: id)).ok.body.json.data)
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}

// MARK: - Mapping

nonisolated extension NewsPage {

    init(_ page: Components.Schemas.Page) {
        self.init(id: page.id, title: page.title, blocks: page.blocks.map(NewsPageBlock.init))
    }

}

nonisolated extension NewsPageBlock {

    init(_ block: Components.Schemas.PageBlock) {
        switch block {
            case .section(let section):
                self = .section(NewsSection(section))
            case .text(let text):
                self = .text(NewsTextBlock(id: text.id, heading: text.heading, text: RichText(text.text)))
            case .banner(let banner):
                self = .banner(NewsBanner(banner))
        }
    }

}

nonisolated extension NewsBanner {

    /// A banner leads to at most one of its address, post or page. An address that is not an
    /// absolute URL leads nowhere.
    init(_ banner: Components.Schemas.PageBannerBlock) {
        let url = banner.url
            .flatMap { URL(string: $0, encodingInvalidCharacters: false) }
            .flatMap { $0.scheme == nil ? nil : $0 }
        let target: NewsPageTarget? = if let url {
            .url(url)
        } else if let post = banner.post {
            .post(NewsItem(post))
        } else if let page = banner.page {
            .page(NewsPageReference(id: page.id, title: page.title))
        } else {
            nil
        }
        self.init(id: banner.id, image: ContentImage(banner.image), title: banner.title, subtitle: banner.subtitle, target: target)
    }

}

nonisolated extension NewsSection {

    init(_ section: Components.Schemas.PageSectionBlock) {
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
