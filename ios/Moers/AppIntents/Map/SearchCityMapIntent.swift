import AppIntents
import UIKit

@available(iOS 17.2, *)
struct SearchCityMapIntent: ShowInAppSearchResultsIntent {
    static let title: LocalizedStringResource = "Search City Map"
    static let description = IntentDescription(
        "Show places, fuel stations and panoramas matching the search.",
        categoryName: "Map",
        searchKeywords: ["Point of Interest", "Address"]
    )
    static let searchScopes: [StringSearchScope] = [.general]

    @Parameter(title: "Search", description: "A name or category on the city map.")
    var criteria: StringSearchCriteria

    static var parameterSummary: some ParameterSummary {
        Summary("Search the map for \(\.$criteria)")
    }

    func perform() async throws -> some IntentResult {
        try await navigate(to: .searchMap(criteria.term))
        return .result()
    }
}

@available(iOS 26, *)
extension SearchCityMapIntent: UISceneAppIntent {}
