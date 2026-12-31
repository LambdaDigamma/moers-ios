import FeedKit
import Foundation

nonisolated struct RadioEpisode: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let summary: String?
    let published: Date?
    let duration: TimeInterval?
    let artwork: URL?
    let page: URL?
    let audio: URL

    func matches(_ text: String) -> Bool {
        text.isEmpty || title.localizedStandardContains(text) || summary?.localizedStandardContains(text) == true
    }
}

nonisolated extension RadioEpisode {
    init?(item: RSSFeedItem) {
        guard let title = item.title?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty,
              let enclosure = item.enclosure?.attributes, enclosure.type?.lowercased().hasPrefix("audio/") == true,
              let audio = Self.httpsURL(enclosure.url) else { return nil }

        self.title = title
        self.audio = audio
        page = Self.httpsURL(item.link)
        let guid = item.guid?.text?.trimmingCharacters(in: .whitespacesAndNewlines)
        id = guid.flatMap { $0.isEmpty ? nil : $0 } ?? (page ?? audio).absoluteString
        published = item.pubDate
        duration = item.iTunes?.duration.flatMap { $0.isFinite && $0 > 0 ? $0 : nil }
        artwork = Self.httpsURL(item.iTunes?.image?.attributes?.href)
        // The RSS description contains HTML and a duplicate image. iTunes provides plain text.
        summary = (item.iTunes?.summary ?? item.iTunes?.subtitle)?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func httpsURL(_ text: String?) -> URL? {
        guard let text, let url = URL(string: text.trimmingCharacters(in: .whitespacesAndNewlines)),
              url.scheme?.lowercased() == "https", url.host() != nil else { return nil }
        return url
    }
}
