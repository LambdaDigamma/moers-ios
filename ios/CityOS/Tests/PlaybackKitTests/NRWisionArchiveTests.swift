import Foundation
import XCTest
@testable import PlaybackKit

nonisolated final class NRWisionArchiveTests: XCTestCase {
    func testParsesRadioKWPodcastMetadataAndSearchesPlainText() throws {
        let episodes = try parse("""
        <item>
            <title>
                Moers &amp; Umgebung
            </title>
            <description><![CDATA[<img src="https://example.org/cover.jpg"><p>HTML</p>]]></description>
            <itunes:image href="https://example.org/cover.jpg" />
            <itunes:summary>  Ein Gespräch über Bäume.  </itunes:summary>
            <itunes:duration>00:55:04</itunes:duration>
            <guid isPermaLink="false">kw-1</guid>
            <link>https://example.org/episode</link>
            <pubDate>Wed, 25 Nov 2026 18:00:00 +0100</pubDate>
            <enclosure url="https://example.org/show.mp3.m4a" length="53962262" type="audio/mpeg"/>
        </item>
        """)
        let episode = try XCTUnwrap(episodes.first)
        XCTAssertEqual(episode.id, "kw-1")
        XCTAssertEqual(episode.title, "Moers & Umgebung")
        XCTAssertEqual(episode.summary, "Ein Gespräch über Bäume.")
        XCTAssertEqual(episode.published, try Date("2026-11-25T17:00:00Z", strategy: .iso8601))
        XCTAssertEqual(episode.duration, 3_304)
        XCTAssertEqual(episode.artwork?.absoluteString, "https://example.org/cover.jpg")
        XCTAssertEqual(episode.page?.absoluteString, "https://example.org/episode")
        XCTAssertEqual(episode.audio.absoluteString, "https://example.org/show.mp3.m4a")
        XCTAssertTrue(episode.matches("moers"))
        XCTAssertTrue(episode.matches("Bäume"))
        XCTAssertFalse(episode.matches("HTML"))
    }

    func testKeepsPlayableItemsOnlyAndUsesStableIDsInDateOrder() throws {
        let episodes = try parse("""
        <item><title>Undated</title><enclosure type="audio/mp4" url="https://example.org/a"/></item>
        <item><title>Older</title><guid>same</guid><pubDate>Thu, 01 Jan 2026 18:00:00 +0100</pubDate>
            <enclosure type="audio/mp4" url="https://example.org/b"/></item>
        <item><title>Duplicate</title><guid>same</guid><enclosure type="audio/mp4" url="https://example.org/c"/></item>
        <item><title>New</title><link>https://example.org/page</link><pubDate>Sat, 31 Jan 2026 18:00:00 +0100</pubDate>
            <enclosure type="audio/mpeg" url="https://example.org/d"/></item>
        <item><title>Video</title><enclosure type="video/mp4" url="https://example.org/e"/></item>
        <item><title>Insecure</title><enclosure type="audio/mpeg" url="http://example.org/f"/></item>
        <item><title>Missing enclosure</title></item>
        <item><title>    </title><enclosure type="audio/mpeg" url="https://example.org/g"/></item>
        """)
        XCTAssertEqual(episodes.map(\.title), ["New", "Older", "Undated"])
        XCTAssertEqual(episodes.map(\.id), ["https://example.org/page", "same", "https://example.org/a"])
    }

    func testEmptyFeedIsDistinctFromUnavailableArchive() throws {
        XCTAssertTrue(try parse("").isEmpty)
        XCTAssertThrowsError(try NRWisionArchive.episodes(in: Data("<html>Unavailable</html>".utf8)))
    }

    private func parse(_ items: String) throws -> [RadioEpisode] {
        let xml = """
        <?xml version="1.0" encoding="utf-8"?>
        <rss xmlns:itunes="http://www.itunes.com/dtds/podcast-1.0.dtd" version="2.0">
          <channel><title>Radio K.W.</title>\(items)</channel>
        </rss>
        """
        return try NRWisionArchive.episodes(in: Data(xml.utf8))
    }
}
