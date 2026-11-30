//
//  NewsArticle.swift
//  moers festival
//

import Foundation

/// A news item with its body: an ordered list of typed blocks.
nonisolated struct NewsArticle: Codable, Equatable, Sendable {

    var item: NewsItem
    var blocks: [NewsBlock]

    init(item: NewsItem, blocks: [NewsBlock] = []) {
        self.item = item
        self.blocks = blocks
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        item = try container.decode(NewsItem.self, forKey: .item)
        blocks = try container.decodeIfPresent([KnownBlock].self, forKey: .blocks)?.compactMap(\.block) ?? []
    }

    /// A block type this version does not know is left out; the rest of the article still shows.
    private nonisolated struct KnownBlock: Decodable {
        let block: NewsBlock?

        init(from decoder: any Decoder) throws {
            block = try? NewsBlock(from: decoder)
        }
    }

}

/// One part of an article body.
///
/// Text between media is one block holding a ProseMirror document. Media are blocks of their
/// own, so the server resolves files and sizes and each block maps to one cell.
nonisolated enum NewsBlock: Equatable, Sendable {

    case text(RichText)
    case image(NewsImage, caption: String?)
    case gallery([NewsImage])
    case video(NewsVideo, caption: String?)
    case quote(text: String, source: String?)
    case link(NewsLink)

}

nonisolated extension NewsBlock: Codable {

    private enum CodingKeys: String, CodingKey {
        case type, text, image, images, video, caption, source, title, url
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(String.self, forKey: .type) {
        case "text":
            self = .text(try container.decode(RichText.self, forKey: .text))
        case "image":
            self = .image(try container.decode(NewsImage.self, forKey: .image), caption: try container.decodeIfPresent(String.self, forKey: .caption))
        case "gallery":
            self = .gallery(try container.decode([NewsImage].self, forKey: .images))
        case "video":
            self = .video(try container.decode(NewsVideo.self, forKey: .video), caption: try container.decodeIfPresent(String.self, forKey: .caption))
        case "quote":
            self = .quote(text: try container.decode(String.self, forKey: .text), source: try container.decodeIfPresent(String.self, forKey: .source))
        case "link":
            self = .link(NewsLink(title: try container.decode(String.self, forKey: .title), url: try container.decode(URL.self, forKey: .url)))
        case let type:
            throw DecodingError.dataCorruptedError(forKey: .type, in: container, debugDescription: "Unknown block type \(type)")
        }
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .text(let text):
            try container.encode("text", forKey: .type)
            try container.encode(text, forKey: .text)
        case .image(let image, let caption):
            try container.encode("image", forKey: .type)
            try container.encode(image, forKey: .image)
            try container.encodeIfPresent(caption, forKey: .caption)
        case .gallery(let images):
            try container.encode("gallery", forKey: .type)
            try container.encode(images, forKey: .images)
        case .video(let video, let caption):
            try container.encode("video", forKey: .type)
            try container.encode(video, forKey: .video)
            try container.encodeIfPresent(caption, forKey: .caption)
        case .quote(let text, let source):
            try container.encode("quote", forKey: .type)
            try container.encode(text, forKey: .text)
            try container.encodeIfPresent(source, forKey: .source)
        case .link(let link):
            try container.encode("link", forKey: .type)
            try container.encode(link.title, forKey: .title)
            try container.encode(link.url, forKey: .url)
        }
    }

}
