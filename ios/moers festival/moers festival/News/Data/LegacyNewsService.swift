//
//  LegacyNewsService.swift
//  moers festival
//

import Foundation
import Core
import ModernNetworking

/// Builds the feed from the endpoints of the previous news tab: a flat list of posts, and a
/// page of blocks for the body of a post.
///
/// These endpoints do not serve sections, so they are composed here. `RemoteNewsService` uses
/// this while a server does not have the sectioned endpoints.
final class LegacyNewsService: NewsService {

    private let client: any HTTPClient
    private let pageSize = 50

    init(client: any HTTPClient) {
        self.client = client
    }

    func feed(cacheMode: CacheMode) async throws -> NewsFeed {
        let posts = try await newestPosts(cacheMode: cacheMode)
        return NewsFeed(composing: posts.map(\.item))
    }

    func article(id: NewsItem.ID, cacheMode: CacheMode) async throws -> NewsArticle {
        let post = try await load(LegacyResource<LegacyPost>.self, path: "posts/\(id)", cacheMode: cacheMode).data
        var article = NewsArticle(item: post.item)
        if let pageID = post.pageID {
            let page = try await load(LegacyResource<LegacyPage>.self, path: "pages/\(pageID)", cacheMode: cacheMode).data
            article.blocks = page.blocks.flatMap(\.newsBlocks)
        }
        if article.blocks.isEmpty, let summary = post.item.summary {
            article.blocks = [.text(RichText(plainText: summary))]
        }
        return article
    }

    /// The endpoint lists the oldest posts first, so the newest are on its last pages. This reads
    /// the last two pages when that is the case, and the first page when the order is newest first.
    private func newestPosts(cacheMode: CacheMode) async throws -> [LegacyPost] {
        let first = try await page(1, cacheMode: cacheMode)
        let lastPage = first.meta.lastPage
        guard lastPage > 1 else { return first.data }

        let last = try await page(lastPage, cacheMode: cacheMode)
        guard last.newest > first.newest else { return first.data }

        let previous = lastPage > 2 ? try await page(lastPage - 1, cacheMode: cacheMode) : first
        return previous.data + last.data
    }

    private func page(_ number: Int, cacheMode: CacheMode) async throws -> LegacyCollection {
        try await load(LegacyCollection.self, path: "news", cacheMode: cacheMode, queryItems: [
            URLQueryItem(name: "page[size]", value: String(pageSize)),
            URLQueryItem(name: "page[number]", value: String(number))
        ])
    }

    private func load<Value: Decodable & Sendable>(
        _ type: Value.Type,
        path: String,
        cacheMode: CacheMode,
        queryItems: [URLQueryItem] = []
    ) async throws -> Value {
        var request = HTTPRequest(path: path)
        request.queryItems = queryItems
        request.cachePolicy = cacheMode.policy

        let response = try await client.load(request).get()
        guard let body = response.body else {
            throw HTTPError(.invalidResponse, request, response, nil)
        }
        return try await Self.decode(type, from: body)
    }

    @concurrent
    private nonisolated static func decode<Value: Decodable & Sendable>(_ type: Value.Type, from data: Data) async throws -> Value {
        try NewsFeed.decoder.decode(type, from: data)
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}

// MARK: - Composing sections

nonisolated extension NewsFeed {

    /// Sorts a flat list of items into the sections of the tab: the newest stories as large
    /// cards, clips, further stories as a list, and pictures without text as a grid.
    init(composing items: [NewsItem]) {
        let newestFirst = items.sorted { ($0.publishedAt ?? .distantPast) > ($1.publishedAt ?? .distantPast) }

        let featured = Array(newestFirst.lazy.filter { $0.image != nil && !$0.title.isEmpty && $0.video == nil }.prefix(5))
        let featuredIDs = Set(featured.map(\.id))
        let other = newestFirst.filter { !featuredIDs.contains($0.id) }

        let sections = [
            NewsSection(id: "featured", layout: .hero, items: featured),
            NewsSection(id: "videos", layout: .videos, title: String(localized: "Videos"), items: other.filter { $0.video != nil }),
            NewsSection(id: "latest", layout: .list, title: String(localized: "More news"), items: other.filter { $0.video == nil && !$0.title.isEmpty }),
            NewsSection(
                id: "instagram",
                layout: .grid,
                title: String(localized: "Instagram"),
                items: other.filter { $0.video == nil && $0.title.isEmpty && $0.image != nil },
                link: NewsLink(title: "@moersfestival", url: URL(string: "https://www.instagram.com/moersfestival/")!)
            )
        ]

        self.init(sections: sections.filter { !$0.items.isEmpty })
    }

}

// MARK: - Legacy responses

private nonisolated struct LegacyResource<Value: Decodable & Sendable>: Decodable, Sendable {
    let data: Value
}

private nonisolated struct LegacyCollection: Decodable, Sendable {

    struct Meta: Decodable, Sendable {
        let lastPage: Int

        enum CodingKeys: String, CodingKey {
            case lastPage = "last_page"
        }
    }

    let data: [LegacyPost]
    let meta: Meta

    var newest: Date {
        data.compactMap(\.publishedAt).max() ?? .distantPast
    }

}

nonisolated struct LegacyPost: Decodable, Sendable {

    struct Extras: Decodable, Sendable {
        let type: String?
    }

    struct Media: Decodable, Sendable {
        let fullURL: URL
        let width: Int?
        let height: Int?
        let alt: String?

        enum CodingKeys: String, CodingKey {
            case fullURL = "full_url"
            case width = "responsive_width"
            case height = "responsive_height"
            case alt
        }
    }

    let id: Int
    let title: String?
    let summary: String?
    let pageID: Int?
    let externalHref: String?
    let publishedAt: Date?
    let extras: Extras?
    let header: Media?

    enum CodingKeys: String, CodingKey {
        case id, title, summary, extras
        case pageID = "page_id"
        case externalHref = "external_href"
        case publishedAt = "published_at"
        case mediaCollections = "media_collections"
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        summary = try container.decodeIfPresent(String.self, forKey: .summary)
        pageID = try container.decodeIfPresent(Int.self, forKey: .pageID)
        externalHref = try container.decodeIfPresent(String.self, forKey: .externalHref)
        publishedAt = try container.decodeIfPresent(Date.self, forKey: .publishedAt)
        // The server sends an empty array in place of an empty object for these two.
        extras = try? container.decodeIfPresent(Extras.self, forKey: .extras)
        let collections = try? container.decodeIfPresent([String: [Media]].self, forKey: .mediaCollections)
        header = collections?["header"]?.first ?? collections?.values.lazy.compactMap(\.first).first
    }

    var item: NewsItem {
        let isInstagram = extras?.type == "instagram"
        var title = (title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        // The importer cuts captions to a title and marks the cut with three dots.
        if isInstagram, title.hasSuffix("...") {
            title = String(title.dropLast(3)) + "…"
        }
        let summary = summary?.trimmingCharacters(in: .whitespacesAndNewlines)

        return NewsItem(
            id: id,
            kind: isInstagram ? .instagram : .article,
            title: title,
            summary: summary?.isEmpty == false ? summary : nil,
            publishedAt: publishedAt,
            image: header.map { NewsImage(url: $0.fullURL, width: $0.width, height: $0.height, alt: $0.alt?.isEmpty == false ? $0.alt : nil) },
            url: externalHref.flatMap { URL(string: $0) }
        )
    }

}

private nonisolated struct LegacyPage: Decodable, Sendable {

    struct Block: Decodable, Sendable {

        struct Content: Decodable, Sendable {
            let title: String?
            let text: RichText?
            let videoID: String?

            enum CodingKeys: String, CodingKey {
                case title, text
                case videoID = "video_id"
            }
        }

        let type: String
        let data: Content?
        let children: [Block]?

        enum CodingKeys: String, CodingKey {
            case type, data, children
        }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            type = try container.decode(String.self, forKey: .type)
            data = try? container.decodeIfPresent(Content.self, forKey: .data)
            children = try container.decodeIfPresent([Block].self, forKey: .children)
        }

        /// Text and YouTube blocks carry over. Other page block types have no place in a news article yet.
        var newsBlocks: [NewsBlock] {
            var blocks: [NewsBlock] = []
            if let title = data?.title, !title.isEmpty {
                blocks.append(.text(RichText(type: "doc", content: [
                    RichText(type: "heading", attrs: .init(level: 2), content: [RichText(type: "text", text: title)])
                ])))
            }
            if let text = data?.text, !text.isEmpty {
                blocks.append(.text(text))
            }
            if type == "youtube-video", let videoID = data?.videoID, let url = URL(string: "https://www.youtube.com/watch?v=\(videoID)") {
                blocks.append(.link(NewsLink(title: String(localized: "Watch on YouTube"), url: url)))
            }
            return blocks + (children ?? []).flatMap(\.newsBlocks)
        }

    }

    let blocks: [Block]

}
