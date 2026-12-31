import AppIntents
import FactoryKit
import Foundation
import FuelFeature

struct FindFuelPricesIntent: AppIntent {
    static let title: LocalizedStringResource = "Find Fuel Prices"
    static let description = IntentDescription(
        "Compare open stations within 10 km of Moers city center. Uses your preferred fuel type if you leave it blank. Prices from Tankerkönig.",
        categoryName: "Fuel Prices",
        searchKeywords: ["Tankerkönig", "Petrol Station"],
        resultValueName: "Fuel Stations"
    )

    @Parameter(title: "Fuel Type", description: "Diesel, Super E5 or Super E10. Defaults to your saved preference.")
    var grade: FuelGrade?

    @Parameter(title: "Maximum Results", description: "The most items to return.", default: 5, inclusiveRange: (1, 25))
    var limit: Int

    static var parameterSummary: some ParameterSummary {
        Summary("Find the cheapest fuel in Moers") {
            \.$grade
            \.$limit
        }
    }

    @MainActor
    func perform() async throws -> some ReturnsValue<[FuelStationEntity]> & ProvidesDialog {
        let fuel = grade ?? FuelGrade(Container.shared.petrolService().petrolType)
        let stations = try await FuelStationEntity.defaultQuery.allEntities()
        let ranked = stations.compactMap { station in
            station.price(for: fuel).map { (station, $0) }
        }.sorted { $0.1 < $1.1 }
        guard let (station, price) = ranked.first else {
            return .result(value: [], dialog: "No open stations are reporting a price for this fuel type.")
        }
        return .result(value: ranked.prefix(limit).map(\.0), dialog: station.priceDialog(for: fuel, price: price))
    }
}
