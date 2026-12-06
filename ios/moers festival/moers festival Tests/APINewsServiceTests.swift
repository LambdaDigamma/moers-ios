import FestivalAPI
import Foundation
import HTTPTypes
import OpenAPIRuntime
import XCTest
@testable import moers_festival

@MainActor
final class APINewsServiceTests: XCTestCase {

    /// Answers every request with the given body and remembers which client was asked.
    private struct StubTransport: ClientTransport {
        let body: String
        let onSend: @Sendable () -> Void

        func send(_ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String) async throws -> (HTTPResponse, HTTPBody?) {
            onSend()
            return (HTTPResponse(status: .ok, headerFields: [.contentType: "application/json"]), HTTPBody(self.body))
        }
    }

    private final class Counter: @unchecked Sendable {
        var cached = 0
        var revalidating = 0
    }

    private func service(answering body: String, counter: Counter = Counter()) -> APINewsService {
        let url = URL(string: "https://moers.app/api")!
        return APINewsService(api: FestivalAPI(
            client: Client(serverURL: url, transport: StubTransport(body: body) { counter.cached += 1 }),
            revalidatingClient: Client(serverURL: url, transport: StubTransport(body: body) { counter.revalidating += 1 })
        ))
    }

    func testFeedMapsSectionsItemsAndMedia() async throws {
        let counter = Counter()
        let feed = try await service(answering: """
        {"data": {"sections": [{"id": "recaps", "layout": "videos", "title": "Daily recaps", "items": [
          {"id": 7, "kind": "video", "title": "Day 1", "summary": null, "published_at": "2026-11-29T09:00:13Z", "url": "https://www.instagram.com/reel/abc/",
           "image": {"url": "https://example.com/a.jpg", "width": 1080, "height": 1350, "alt": null},
           "video": {"url": "https://example.com/a.m3u8", "poster_url": "https://example.com/p.jpg", "width": 1080, "height": 1920, "duration": 34.5}}],
          "link": {"title": "@moersfestival", "url": "https://www.instagram.com/moersfestival/"}}]}}
        """, counter: counter).feed(revalidating: true)

        XCTAssertEqual(feed, NewsFeed(sections: [NewsSection(
            id: "recaps",
            layout: .videos,
            title: "Daily recaps",
            items: [NewsItem(
                id: 7,
                kind: .video,
                title: "Day 1",
                summary: nil,
                publishedAt: Date(timeIntervalSince1970: 1_795_942_813),
                image: ContentImage(url: URL(string: "https://example.com/a.jpg")!, width: 1080, height: 1350, alt: nil),
                video: ContentVideo(url: URL(string: "https://example.com/a.m3u8")!, posterURL: URL(string: "https://example.com/p.jpg")!, width: 1080, height: 1920, duration: 34.5),
                url: URL(string: "https://www.instagram.com/reel/abc/")
            )],
            link: ContentLink(title: "@moersfestival", url: URL(string: "https://www.instagram.com/moersfestival/")!)
        )]))
        XCTAssertEqual(counter.revalidating, 1)
        XCTAssertEqual(counter.cached, 0)
    }

    func testArticleMapsEveryBlockType() async throws {
        let article = try await service(answering: """
        {"data": {"item": {"id": 1, "kind": "article", "title": "T", "summary": null, "published_at": null, "url": "https://moers.app/news/1"}, "blocks": [
          {"type": "text", "text": {"type": "doc", "content": [{"type": "heading", "attrs": {"level": 2, "textAlign": "left"}, "content": [{"type": "text", "text": "Head", "marks": [{"type": "link", "attrs": {"href": "https://example.com", "target": "_blank"}}]}]}]}},
          {"type": "image", "image": {"url": "https://example.com/i.jpg", "width": 800, "height": 600, "alt": "Stage"}, "caption": "On stage"},
          {"type": "gallery", "images": [{"url": "https://example.com/g.jpg", "width": null, "height": null, "alt": null}]},
          {"type": "video", "video": {"url": "https://example.com/v.m3u8", "poster_url": null, "width": null, "height": null, "duration": 12.5}, "caption": null},
          {"type": "quote", "text": "Improvise!", "source": "The festival"},
          {"type": "link", "title": "Programme", "url": "https://www.moers-festival.de/programm"}
        ]}}
        """).article(id: 1)

        XCTAssertEqual(article.blocks, [
            .text(RichText(type: "doc", content: [RichText(type: "heading", attrs: .init(level: 2), content: [
                RichText(type: "text", text: "Head", marks: [.init(type: "link", attrs: .init(href: "https://example.com"))])
            ])])),
            .image(ContentImage(url: URL(string: "https://example.com/i.jpg")!, width: 800, height: 600, alt: "Stage"), caption: "On stage"),
            .gallery([ContentImage(url: URL(string: "https://example.com/g.jpg")!)]),
            .video(ContentVideo(url: URL(string: "https://example.com/v.m3u8")!, duration: 12.5), caption: nil),
            .quote(text: "Improvise!", source: "The festival"),
            .link(ContentLink(title: "Programme", url: URL(string: "https://www.moers-festival.de/programm")!)),
        ])
    }

    func testCacheKeepsAFeedBetweenLaunches() async throws {
        var cache = NewsFeedCache()
        cache.fileURL = URL.temporaryDirectory.appending(path: "news-feed-\(UUID().uuidString).json")
        let feed = NewsFeed(sections: [NewsSection(id: "latest", layout: .list, title: nil, items: [
            NewsItem(id: 1, kind: .article, title: "T", publishedAt: Date(timeIntervalSince1970: 1_795_942_813))
        ])])

        await cache.save(feed)

        let loaded = await cache.load()
        XCTAssertEqual(loaded, feed)
    }

}
