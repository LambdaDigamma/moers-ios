import AppIntents
import Foundation

struct GetLocalNewsIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Local News"
    static let description = IntentDescription(
        "Get the latest Moers headlines and links, optionally filtered by headline or publisher.",
        categoryName: "News & Radio",
        searchKeywords: ["Headlines", "Press"],
        resultValueName: "News Articles"
    )

    @Parameter(title: "Search", description: "Words from the headline or publisher name.")
    var search: String?

    @Parameter(title: "Maximum Results", description: "The most items to return.", default: 5, inclusiveRange: (1, 25))
    var limit: Int

    static var parameterSummary: some ParameterSummary {
        Summary("Get up to \(\.$limit) news articles") { \.$search }
    }

    func perform() async throws -> some ReturnsValue<[LocalNewsEntity]> & ProvidesDialog {
        let term = search?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let query = LocalNewsEntity.defaultQuery
        let articles = try await query.load()
        let result = Array(articles.lazy.filter { term.isEmpty || query.matches($0, text: term) }.prefix(limit))
        guard !result.isEmpty else { return .result(value: result, dialog: "No matching news articles.") }
        let headlines = result.prefix(3).map(\.headline).joined(separator: ". ")
        return .result(value: result, dialog: "\(headlines)")
    }
}
