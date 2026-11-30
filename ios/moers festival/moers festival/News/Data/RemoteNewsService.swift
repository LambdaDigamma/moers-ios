//
//  RemoteNewsService.swift
//  moers festival
//

import Foundation
import Core
import ModernNetworking

/// Loads the feed and articles from the sectioned news endpoints.
///
/// A server that does not have these endpoints yet answers 404. The content then comes from
/// the endpoints of the previous news tab, so the app works before and after the backend ships them.
final class RemoteNewsService: NewsService {

    private let client: any HTTPClient
    private let legacy: LegacyNewsService

    init(client: any HTTPClient) {
        self.client = client
        self.legacy = LegacyNewsService(client: client)
    }

    func feed(cacheMode: CacheMode) async throws -> NewsFeed {
        if let feed = try await load(NewsFeed.self, path: "news/feed", cacheMode: cacheMode) {
            return feed
        }
        return try await legacy.feed(cacheMode: cacheMode)
    }

    func article(id: NewsItem.ID, cacheMode: CacheMode) async throws -> NewsArticle {
        if let article = try await load(NewsArticle.self, path: "news/\(id)", cacheMode: cacheMode) {
            return article
        }
        return try await legacy.article(id: id, cacheMode: cacheMode)
    }

    /// Returns nil when the server does not know the path.
    private func load<Value: Decodable & Sendable>(_ type: Value.Type, path: String, cacheMode: CacheMode) async throws -> Value? {
        var request = HTTPRequest(path: path)
        request.cachePolicy = cacheMode.policy

        let response = try await client.load(request).get()
        if response.statusCode == .notFound {
            return nil
        }
        guard let body = response.body else {
            throw HTTPError(.invalidResponse, request, response, nil)
        }
        return try await Self.decode(type, from: body)
    }

    @concurrent
    private nonisolated static func decode<Value: Decodable & Sendable>(_ type: Value.Type, from data: Data) async throws -> Value {
        try NewsFeed.decoder.decode(Envelope<Value>.self, from: data).data
    }

    private nonisolated struct Envelope<Value: Decodable & Sendable>: Decodable, Sendable {
        let data: Value
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
