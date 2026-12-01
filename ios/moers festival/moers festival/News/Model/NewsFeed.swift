//
//  NewsFeed.swift
//  moers festival
//

import Foundation

/// The content of the news tab: ordered sections, each with a layout the app knows how to draw.
///
/// Mapped from the festival API in APINewsService. The Codable form is the copy kept on disk
/// between launches (NewsFeedCache).
nonisolated struct NewsFeed: Codable, Equatable, Sendable {

    var sections: [NewsSection]

    init(sections: [NewsSection] = []) {
        self.sections = sections
    }

    var isEmpty: Bool {
        sections.allSatisfy(\.items.isEmpty)
    }

}

nonisolated struct NewsSection: Codable, Equatable, Identifiable, Sendable {

    /// How a section is laid out.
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

nonisolated struct NewsItem: Codable, Equatable, Identifiable, Sendable {

    /// What an item is.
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
