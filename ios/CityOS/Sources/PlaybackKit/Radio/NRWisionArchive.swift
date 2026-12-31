import FeedKit
import Foundation

nonisolated enum NRWisionArchive {
    static let page = URL(string: "https://www.nrwision.de/mediathek/radiosender/radio-kw/")!
    static let feed = page.appending(path: "rss/100/feed.rss")

    @concurrent
    static func load() async throws -> [RadioEpisode] {
        let (data, response) = try await URLSession.shared.data(from: feed)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        try Task.checkCancellation()
        return try episodes(in: data)
    }

    static func episodes(in data: Data) throws -> [RadioEpisode] {
        guard let channel = try RSSFeed(data: data).channel else { throw URLError(.cannotParseResponse) }
        var seen = Set<RadioEpisode.ID>()
        return (channel.items ?? []).compactMap(RadioEpisode.init(item:))
            .filter { seen.insert($0.id).inserted }
            .sorted { ($0.published ?? .distantPast) > ($1.published ?? .distantPast) }
    }
}
