import AppIntents
import UIKit

struct OpenLocalNewsIntent: OpenIntent {
    static let title: LocalizedStringResource = "Open News Article"
    static let description = IntentDescription(
        "Read a news article on the publisher’s website.",
        categoryName: "News & Radio",
        searchKeywords: ["Headlines", "Press"]
    )

    @Parameter(title: "News Article", description: "An article from the local news feed.")
    var target: LocalNewsEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Open \(\.$target)")
    }

    func perform() async throws -> some IntentResult {
        guard target.link.isCityWebLink else { throw CityIntentError.missingItem }
        try await navigate(to: .news(target.link))
        return .result()
    }
}

@available(iOS 26, *)
extension OpenLocalNewsIntent: UISceneAppIntent {}
