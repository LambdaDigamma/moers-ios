import AppIntents
import UIKit

struct OpenRadioBroadcastIntent: OpenIntent {
    static let title: LocalizedStringResource = "Open Broadcast Page"
    static let description = IntentDescription(
        "Show the official page for a community radio broadcast.",
        categoryName: "News & Radio",
        searchKeywords: ["Radio K.W.", "Radio Show"]
    )

    @Parameter(title: "Community Radio Broadcast", description: "A current or upcoming broadcast on Radio K.W.")
    var target: RadioBroadcastEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Open the broadcast page for \(\.$target)")
    }

    func perform() async throws -> some IntentResult {
        guard let url = target.website, url.isCityWebLink else { throw CityIntentError.noBroadcastPage }
        try await navigate(to: .broadcast(url))
        return .result()
    }
}

@available(iOS 26, *)
extension OpenRadioBroadcastIntent: UISceneAppIntent {}
