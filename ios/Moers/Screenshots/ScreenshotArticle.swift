#if DEBUG && targetEnvironment(simulator)
import Foundation

struct ScreenshotArticle: Decodable {
    let title: String
    let summary: String
    let photo: String
    let minutesAgo: Double

    func rssItem(id: Int, directory: URL) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss Z"
        let date = formatter.string(from: Date(timeIntervalSinceNow: -minutesAgo * 60))
        let image = directory.appending(path: "photos/\(photo).jpg").absoluteString
            .replacingOccurrences(of: "&", with: "&amp;")
        return """
            <item>
            <title><![CDATA[\(title)]]></title>
            <link>https://mein-moers.example/\(id)</link><guid>article\(id)</guid>
            <description><![CDATA[\(summary)]]></description>
            <enclosure url="\(image)" type="image/jpeg"/>
            <pubDate>\(date)</pubDate>
            </item>
            """
    }
}
#endif
