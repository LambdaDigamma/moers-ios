import UIKit
import XCTest
@testable import moers_festival

final class NewsFeedTests: XCTestCase {

    private func item(_ id: Int, title: String = "Title", daysAgo: Double, image: Bool = true, video: Bool = false) -> NewsItem {
        NewsItem(
            id: id,
            kind: .instagram,
            title: title,
            publishedAt: Date(timeIntervalSince1970: 1_800_000_000 - daysAgo * 86_400),
            image: image ? NewsImage(url: URL(string: "https://example.com/\(id).jpg")!) : nil,
            video: video ? NewsVideo(url: URL(string: "https://example.com/\(id).m3u8")!) : nil
        )
    }

    func testComposingPutsNewestStoriesFirstAndSortsTheRestIntoSections() {
        let items = (1...8).map { item($0, daysAgo: Double($0)) }
            + [item(20, title: "", daysAgo: 0.5), item(21, daysAgo: 0.1, video: true), item(22, daysAgo: 9, image: false)]

        let feed = NewsFeed(composing: items.shuffled())

        XCTAssertEqual(feed.sections.map(\.id), ["featured", "videos", "latest", "instagram"])
        XCTAssertEqual(feed.sections.map(\.layout), [.hero, .videos, .list, .grid])
        XCTAssertEqual(feed.sections[0].items.map(\.id), [1, 2, 3, 4, 5])
        XCTAssertEqual(feed.sections[1].items.map(\.id), [21])
        XCTAssertEqual(feed.sections[2].items.map(\.id), [6, 7, 8, 22])
        XCTAssertEqual(feed.sections[3].items.map(\.id), [20])
    }

    func testComposingLeavesOutEmptySections() {
        XCTAssertEqual(NewsFeed(composing: [item(1, daysAgo: 1)]).sections.map(\.id), ["featured"])
        XCTAssertTrue(NewsFeed(composing: []).isEmpty)
    }

    func testContractDecodesAndToleratesUnknownValues() throws {
        let json = """
        {"sections": [{
          "id": "recaps", "layout": "something-new", "title": "Daily recaps",
          "link": {"title": "@moersfestival", "url": "https://www.instagram.com/moersfestival/"},
          "items": [{
            "id": 7, "kind": "podcast", "title": "Day 1", "published_at": "2026-11-29T09:00:13.000000Z",
            "image": {"url": "https://example.com/a.jpg", "width": 1080, "height": 1350},
            "video": {"url": "https://example.com/a.m3u8", "poster_url": "https://example.com/p.jpg", "width": 1080, "height": 1920, "duration": 34.5}
          }]
        }]}
        """
        let feed = try NewsFeed.decoder.decode(NewsFeed.self, from: Data(json.utf8))
        let section = try XCTUnwrap(feed.sections.first)
        let item = try XCTUnwrap(section.items.first)

        XCTAssertEqual(section.layout, .list)
        XCTAssertEqual(item.kind, .article)
        XCTAssertEqual(item.publishedAt, Date(timeIntervalSince1970: 1_795_942_813))
        XCTAssertEqual(item.video?.aspectRatio, 0.5625)
        XCTAssertEqual(try NewsFeed.decoder.decode(NewsFeed.self, from: NewsFeed.encoder.encode(feed)), feed)
    }

    func testArticleSkipsBlocksItDoesNotKnow() throws {
        let json = """
        {"item": {"id": 1, "kind": "article", "title": "T"}, "blocks": [
          {"type": "text", "text": {"type": "doc", "content": [{"type": "paragraph", "content": [
            {"type": "text", "text": "Hello ", "marks": [{"type": "bold"}, {"type": "sparkle"}]},
            {"type": "mention", "attrs": {"id": 4}, "content": [{"type": "text", "text": "@you"}]}]}]}},
          {"type": "hologram", "data": 1},
          {"type": "quote", "text": "Q", "source": "S"},
          {"type": "gallery", "images": [{"url": "https://example.com/a.jpg"}]}
        ]}
        """
        let article = try NewsFeed.decoder.decode(NewsArticle.self, from: Data(json.utf8))

        XCTAssertEqual(article.blocks.count, 3)
        guard case .text(let document) = article.blocks[0] else { return XCTFail("Expected text") }
        XCTAssertEqual(document.plainText, "Hello @you")
    }

    func testLegacyPostMapsToItemAndToleratesEmptyArraysForObjects() throws {
        let json = """
        [{"id": 1, "title": "Caption that was cut...", "summary": " Caption that was cut off here ", "page_id": null,
          "external_href": "https://www.instagram.com/p/abc", "published_at": "2026-11-29T09:00:13.000000Z",
          "extras": {"guid": "x", "type": "instagram"},
          "media_collections": {"header": [{"full_url": "https://example.com/a.jpg", "responsive_width": null, "responsive_height": null, "alt": null}]}},
         {"id": 2, "title": "Eure Bühne!", "summary": null, "extras": [], "media_collections": []}]
        """
        let posts = try NewsFeed.decoder.decode([LegacyPost].self, from: Data(json.utf8))

        XCTAssertEqual(posts[0].item.kind, .instagram)
        XCTAssertEqual(posts[0].item.title, "Caption that was cut…")
        XCTAssertEqual(posts[0].item.summary, "Caption that was cut off here")
        XCTAssertEqual(posts[0].item.image?.url.absoluteString, "https://example.com/a.jpg")
        XCTAssertEqual(posts[1].item.kind, .article)
        XCTAssertNil(posts[1].item.image)
    }

    @MainActor
    func testRichTextRendersMarksListsAndUnknownNodes() {
        let document = RichText(type: "doc", content: [
            RichText(type: "heading", attrs: .init(level: 2), content: [RichText(type: "text", text: "Head")]),
            RichText(type: "paragraph", content: [
                RichText(type: "text", text: "bold", marks: [.init(type: "bold")]),
                RichText(type: "hardBreak"),
                RichText(type: "text", text: "link", marks: [.init(type: "link", attrs: .init(href: "https://example.com"))])
            ]),
            RichText(type: "orderedList", attrs: .init(start: 3), content: [
                RichText(type: "listItem", content: [RichText(type: "paragraph", content: [RichText(type: "text", text: "three")])])
            ]),
            RichText(type: "callout", content: [RichText(type: "paragraph", content: [RichText(type: "text", text: "kept")])])
        ])

        let text = RichTextRenderer(traits: UITraitCollection(preferredContentSizeCategory: .large)).attributedString(for: document)

        XCTAssertEqual(text.string, "Head\nbold\u{2028}link\n3.\tthree\nkept")
        let boldFont = text.attribute(.font, at: 5, effectiveRange: nil) as? UIFont
        XCTAssertEqual(boldFont?.fontDescriptor.symbolicTraits.contains(.traitBold), true)
        XCTAssertEqual(text.attribute(.link, at: 10, effectiveRange: nil) as? URL, URL(string: "https://example.com"))
    }

}
