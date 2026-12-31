import AppIntents
import Foundation

struct GetCommunityRadioIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Community Radio Schedule"
    static let description = IntentDescription(
        "Get current and upcoming community radio broadcasts.",
        categoryName: "News & Radio",
        searchKeywords: ["Radio K.W.", "Radio Show"],
        resultValueName: "Broadcasts"
    )

    @Parameter(title: "Search", description: "Words from a broadcast title.")
    var search: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Get the community radio schedule") { \.$search }
    }

    func perform() async throws -> some ReturnsValue<[RadioBroadcastEntity]> & ProvidesDialog {
        let query = RadioBroadcastEntity.defaultQuery
        let broadcasts = Array(try await query.entities(matching: search ?? "").prefix(8))
        guard let first = broadcasts.first else {
            return .result(value: broadcasts, dialog: "No upcoming broadcasts match your search.")
        }
        return .result(value: broadcasts, dialog: "\(first.title), \(first.start.formatted()).")
    }
}
