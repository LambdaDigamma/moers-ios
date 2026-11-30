//
//  SampleNewsService.swift
//  moers festival
//

#if DEBUG

import Foundation
import ModernNetworking

/// A feed with every kind of section and block, for trying the tab without the backend.
/// Launch the app with `-NewsSampleFeed` to use it.
final class SampleNewsService: NewsService {

    static var isRequested: Bool {
        CommandLine.arguments.contains("-NewsSampleFeed")
    }

    private static let stream = URL(string: "https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_fmp4/master.m3u8")!

    private static func picture(_ seed: Int, width: Int = 1080, height: Int = 1350) -> NewsImage {
        NewsImage(url: URL(string: "https://picsum.photos/seed/moers\(seed)/\(width)/\(height)")!, width: width, height: height, alt: "Sample picture \(seed)")
    }

    private static func item(_ id: Int, _ kind: NewsItem.Kind, _ title: String, hasVideo: Bool = false) -> NewsItem {
        NewsItem(
            id: id,
            kind: kind,
            title: title,
            summary: "A short summary of the item, as it would come from the editor.",
            publishedAt: Date.now.addingTimeInterval(TimeInterval(-id * 20 * 60 * 60)),
            image: picture(id),
            video: hasVideo ? NewsVideo(url: stream, posterURL: picture(id, width: 720, height: 1280).url, width: 1080, height: 1920, duration: 34) : nil,
            url: URL(string: "https://www.moers-festival.de/")
        )
    }

    func feed(cacheMode: CacheMode) async throws -> NewsFeed {
        NewsFeed(sections: [
            NewsSection(id: "featured", layout: .hero, items: [
                Self.item(1, .article, "The programme of the 56th moers festival is out"),
                Self.item(2, .article, "Four days, six stages: how to find your way around")
            ]),
            NewsSection(id: "recaps", layout: .videos, title: "Daily recaps", items: (11...15).map {
                Self.item($0, .video, "Recap: day \($0 - 10)", hasVideo: true)
            }),
            NewsSection(id: "latest", layout: .list, title: "More news", items: (21...25).map {
                Self.item($0, .article, "A further story with a title that runs over two lines")
            }),
            NewsSection(
                id: "instagram", layout: .grid, title: "Instagram",
                items: (31...39).map { Self.item($0, .instagram, "") },
                link: NewsLink(title: "@moersfestival", url: URL(string: "https://www.instagram.com/moersfestival/")!)
            )
        ])
    }

    func article(id: NewsItem.ID, cacheMode: CacheMode) async throws -> NewsArticle {
        let paragraph = RichText(type: "paragraph", content: [
            RichText(type: "text", text: "A paragraph with "),
            RichText(type: "text", text: "bold", marks: [.init(type: "bold")]),
            RichText(type: "text", text: ", "),
            RichText(type: "text", text: "italic", marks: [.init(type: "italic")]),
            RichText(type: "text", text: " and a "),
            RichText(type: "text", text: "link", marks: [.init(type: "link", attrs: .init(href: "https://www.moers-festival.de/"))]),
            RichText(type: "text", text: ". It runs on for a while, so that the column wraps over several lines the way a real story does.")
        ])
        let list = RichText(type: "bulletList", content: ["Thursday: opening", "Friday: the long night", "Monday: the finale"].map {
            RichText(type: "listItem", content: [RichText(type: "paragraph", content: [RichText(type: "text", text: $0)])])
        })
        let heading = RichText(type: "heading", attrs: .init(level: 2), content: [RichText(type: "text", text: "What to expect")])

        return NewsArticle(item: Self.item(id, .article, "The programme of the 56th moers festival is out"), blocks: [
            .text(RichText(type: "doc", content: [paragraph, heading, paragraph, list])),
            .video(NewsVideo(url: Self.stream, posterURL: nil, width: 1920, height: 1080, duration: 60), caption: "A clip inside the story."),
            .quote(text: "This is not a jazz festival.", source: "Someone on a banner"),
            .gallery((41...44).map { Self.picture($0, width: 1200, height: 900) }),
            .image(Self.picture(50, width: 1200, height: 800), caption: "A picture with a caption."),
            .text(RichText(type: "doc", content: [paragraph])),
            .link(NewsLink(title: "Tickets", url: URL(string: "https://www.moers-festival.de/tickets/")!))
        ])
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}

#endif
