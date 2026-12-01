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
            link: section.link.flatMap(NewsLink.init)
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
            image: item.image.flatMap(NewsImage.init),
            video: item.video.flatMap(NewsVideo.init),
            url: URL(string: item.url)
        )
    }

}

nonisolated extension NewsImage {

    init?(_ image: Components.Schemas.Image) {
        guard let url = URL(string: image.url) else { return nil }
        self.init(url: url, width: image.width, height: image.height, alt: image.alt)
    }

}

nonisolated extension NewsVideo {

    init?(_ video: Components.Schemas.Video) {
        guard let url = URL(string: video.url) else { return nil }
        self.init(url: url, posterURL: video.posterUrl.flatMap(URL.init(string:)), width: video.width, height: video.height, duration: video.duration)
    }

}

nonisolated extension NewsLink {

    init?(_ link: Components.Schemas.Link) {
        guard let url = URL(string: link.url) else { return nil }
        self.init(title: link.title, url: url)
    }

}

nonisolated extension NewsArticle {

    init(_ article: Components.Schemas.NewsArticle) {
        self.init(item: NewsItem(article.item), blocks: article.blocks.compactMap(NewsBlock.init))
    }

}

nonisolated extension NewsBlock {

    /// Nil for a media block whose address is not a valid URL.
    init?(_ block: Components.Schemas.ContentBlock) {
        switch block {
            case .text(let text):
                self = .text(RichText(text.text))
            case .image(let image):
                guard let picture = NewsImage(image.image) else { return nil }
                self = .image(picture, caption: image.caption)
            case .gallery(let gallery):
                self = .gallery(gallery.images.compactMap(NewsImage.init))
            case .video(let video):
                guard let clip = NewsVideo(video.video) else { return nil }
                self = .video(clip, caption: video.caption)
            case .quote(let quote):
                self = .quote(text: quote.text, source: quote.source)
            case .link(let link):
                guard let url = URL(string: link.url) else { return nil }
                self = .link(NewsLink(title: link.title, url: url))
        }
    }

}

nonisolated extension RichText {

    init(_ node: Components.Schemas.RichTextNode) {
        self.init(
            type: node._type,
            text: node.text,
            attrs: node.attrs.map { Attributes(level: $0.level, start: $0.start, href: $0.href) },
            content: node.content?.map(RichText.init),
            marks: node.marks?.map { Mark(type: $0._type, attrs: $0.attrs.map { Attributes(href: $0.href) }) }
        )
    }

}
