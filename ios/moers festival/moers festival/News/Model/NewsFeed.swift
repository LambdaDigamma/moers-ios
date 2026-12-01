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
    var link: NewsLink?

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
    var image: NewsImage?
    var video: NewsVideo?
    /// Where the item lives on the web: the Instagram post or the page on the festival site.
    var url: URL?

    enum CodingKeys: String, CodingKey {
        case id, kind, title, summary, image, video, url
        case publishedAt = "published_at"
    }

}

nonisolated struct NewsImage: Codable, Equatable, Sendable {

    var url: URL
    var width: Int?
    var height: Int?
    var alt: String?

    /// Width divided by height, when the server knows the size.
    var aspectRatio: CGFloat? {
        guard let width, let height, width > 0, height > 0 else { return nil }
        return CGFloat(width) / CGFloat(height)
    }

}

nonisolated struct NewsVideo: Codable, Equatable, Sendable {

    /// An HLS playlist or a video file the system player can open.
    var url: URL
    var posterURL: URL?
    var width: Int?
    var height: Int?
    var duration: TimeInterval?

    enum CodingKeys: String, CodingKey {
        case url, width, height, duration
        case posterURL = "poster_url"
    }

    var aspectRatio: CGFloat? {
        guard let width, let height, width > 0, height > 0 else { return nil }
        return CGFloat(width) / CGFloat(height)
    }

}

nonisolated struct NewsLink: Codable, Equatable, Sendable {

    var title: String
    var url: URL

}
