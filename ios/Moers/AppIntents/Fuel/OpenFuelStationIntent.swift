import AppIntents
import UIKit

struct OpenFuelStationIntent: OpenIntent {
    static let title: LocalizedStringResource = "Open Fuel Station"
    static let description = IntentDescription(
        "Show a fuel station and its current prices.",
        categoryName: "Fuel Prices",
        searchKeywords: ["Tankerkönig", "Petrol Station"]
    )

    @Parameter(title: "Fuel Station", description: "A station within 10 km of Moers city center.")
    var target: FuelStationEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Open \(\.$target)")
    }

    func perform() async throws -> some IntentResult {
        try await navigate(to: .station(target.id))
        return .result()
    }
}

@available(iOS 26, *)
extension OpenFuelStationIntent: UISceneAppIntent {}
