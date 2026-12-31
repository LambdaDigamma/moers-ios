import AppIntents
import FactoryKit
import Foundation
import FuelFeature

struct GetFuelPriceIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Fuel Price"
    static let description = IntentDescription(
        "Get the price in euros per liter for one open station. Prices from Tankerkönig.",
        categoryName: "Fuel Prices",
        searchKeywords: ["Tankerkönig", "Diesel"],
        resultValueName: "Price per Liter"
    )

    @Parameter(
        title: "Fuel Station",
        description: "A station within 10 km of Moers city center.",
        requestValueDialog: "Which fuel station?"
    )
    var station: FuelStationEntity

    @Parameter(title: "Fuel Type", description: "Diesel, Super E5 or Super E10. Defaults to your saved preference.")
    var grade: FuelGrade?

    static var parameterSummary: some ParameterSummary {
        Summary("Get the fuel price at \(\.$station)") { \.$grade }
    }

    @MainActor
    func perform() async throws -> some ReturnsValue<Double> & ProvidesDialog {
        let fuel = grade ?? FuelGrade(Container.shared.petrolService().petrolType)
        guard let price = station.price(for: fuel) else { throw CityIntentError.noFuelPrice }
        return .result(value: price, dialog: station.priceDialog(for: fuel, price: price))
    }
}
