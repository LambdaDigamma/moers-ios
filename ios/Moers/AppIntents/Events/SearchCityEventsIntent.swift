import AppIntents
import UIKit

@available(iOS 17.2, *)
struct SearchCityEventsIntent: ShowInAppSearchResultsIntent {
    static let title: LocalizedStringResource = "Search Events in Mein Moers"
    static let description = IntentDescription(
        "Show matching events in the event list.",
        categoryName: "Events",
        searchKeywords: ["Event Calendar", "Venue"]
    )
    static let searchScopes: [StringSearchScope] = [.general]

    @Parameter(title: "Search", description: "Event name, venue or organizer.")
    var criteria: StringSearchCriteria

    static var parameterSummary: some ParameterSummary {
        Summary("Show events matching \(\.$criteria)")
    }

    func perform() async throws -> some IntentResult {
        try await navigate(to: .searchEvents(criteria.term))
        return .result()
    }
}

@available(iOS 26, *)
extension SearchCityEventsIntent: UISceneAppIntent {}
