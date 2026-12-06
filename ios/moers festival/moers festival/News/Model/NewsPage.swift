//
//  NewsPage.swift
//  moers festival
//

import Foundation

/// A page built by the editors: the news tab, or a page a banner leads to. Its blocks are drawn
/// in order, each in the way the app knows for its type.
///
/// Mapped from the festival API in APINewsService. The Codable form is the copy kept on disk
/// between launches (NewsFeedCache).
nonisolated struct NewsPage: Codable, Equatable, Identifiable, Sendable {

    var id: String
    var title: String
    var blocks: [NewsPageBlock]

    init(id: String, title: String, blocks: [NewsPageBlock] = []) {
        self.id = id
        self.title = title
        self.blocks = blocks
    }

    /// Nothing on the page would be drawn.
    var isEmpty: Bool {
        blocks.allSatisfy(\.isEmpty)
    }

}

/// Which page to load.
nonisolated enum NewsPageSource: Hashable, Sendable {
    /// The page the editors assigned to the news tab.
    case newsScreen
    /// A page by its identifier, such as one a banner leads to.
    case page(NewsPage.ID)
}

nonisolated enum NewsPageBlock: Codable, Equatable, Identifiable, Sendable {

    case section(NewsSection)
    case text(NewsTextBlock)
    case banner(NewsBanner)

    var id: String {
        switch self {
            case .section(let section): section.id
            case .text(let text): text.id
            case .banner(let banner): banner.id
        }
    }

    var isEmpty: Bool {
        switch self {
            case .section(let section): section.items.isEmpty
            case .text(let text): text.heading?.isEmpty != false && text.text.isEmpty
            case .banner: false
        }
    }

}

nonisolated struct NewsSection: Codable, Equatable, Identifiable, Sendable {

    enum Layout: String, Codable, Sendable {
        /// Large cards that page horizontally.
        case hero
        /// A horizontal row of clips that play in place.
        case videos
        /// Rows with a title and a small picture.
        case list
        /// Square picture tiles.
        case grid
    }

    var id: String
    var layout: Layout
    var title: String?
    var items: [NewsItem]
    /// A link shown in the section header, such as the festival's Instagram profile.
    var link: ContentLink?

}

/// A run of text with an optional heading.
nonisolated struct NewsTextBlock: Codable, Equatable, Identifiable, Sendable {

    var id: String
    var heading: String?
    var text: RichText

}

/// A picture with a title that can lead somewhere.
nonisolated struct NewsBanner: Codable, Equatable, Identifiable, Sendable {

    var id: String
    /// Nil when the server sent an address that is not a URL.
    var image: ContentImage?
    var title: String
    var subtitle: String?
    /// Nil when the banner only informs and cannot be tapped.
    var target: NewsPageTarget?

}

/// Where a tap on a page leads.
nonisolated enum NewsPageTarget: Codable, Equatable, Sendable {
    /// A web page or another app.
    case url(URL)
    /// A news item, opened in the app.
    case post(NewsItem)
    /// Another page, opened in the app.
    case page(NewsPageReference)
}

nonisolated struct NewsPageReference: Codable, Hashable, Sendable {

    var id: NewsPage.ID
    var title: String

}

nonisolated struct NewsItem: Codable, Equatable, Identifiable, Sendable {

    enum Kind: String, Codable, Sendable {
        case article
        case video
        case instagram
    }

    var id: Int
    var kind: Kind
    var title: String
    var summary: String?
    var publishedAt: Date?
    var image: ContentImage?
    var video: ContentVideo?
    /// Where the item lives on the web: the Instagram post or the page on the festival site.
    var url: URL?

    enum CodingKeys: String, CodingKey {
        case id, kind, title, summary, image, video, url
        case publishedAt = "published_at"
    }

}
