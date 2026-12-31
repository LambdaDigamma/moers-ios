import AppIntents
import UIKit

struct OpenCityPlaceIntent: OpenIntent {
    static let title: LocalizedStringResource = "Show Place on Map"
    static let description = IntentDescription(
        "Show the place and its details on the city map.",
        categoryName: "Map",
        searchKeywords: ["Point of Interest", "Address"]
    )

    @Parameter(title: "City Place", description: "A public place from the city map.")
    var target: CityPlaceEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Show \(\.$target) on the map")
    }

    func perform() async throws -> some IntentResult {
        try await navigate(to: .place(target.id))
        return .result()
    }
}

@available(iOS 26, *)
extension OpenCityPlaceIntent: UISceneAppIntent {}
