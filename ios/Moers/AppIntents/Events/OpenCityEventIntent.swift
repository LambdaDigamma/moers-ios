import AppIntents
import UIKit

struct OpenCityEventIntent: OpenIntent {
    static let title: LocalizedStringResource = "Open City Event"
    static let description = IntentDescription(
        "Show the event details, venue and published schedule.",
        categoryName: "Events",
        searchKeywords: ["Venue", "Event Calendar"]
    )

    @Parameter(title: "City Event", description: "An upcoming event in Moers.")
    var target: CityEventEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Open \(\.$target)")
    }

    init() {}

    init(event: CityEventEntity) {
        target = event
    }

    func perform() async throws -> some IntentResult {
        try await navigate(to: .event(target.event))
        return .result()
    }
}

@available(iOS 26, *)
extension OpenCityEventIntent: UISceneAppIntent {}
