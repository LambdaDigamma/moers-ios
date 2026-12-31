import AppIntents
import Foundation

struct GetFreeParkingSpacesIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Free Parking Spaces"
    static let description = IntentDescription(
        "Get the number of free spaces at a car park.",
        categoryName: "Parking",
        searchKeywords: ["Occupancy", "Parking Garage"],
        resultValueName: "Free Spaces"
    )

    @Parameter(
        title: "Car Park",
        description: "A car park in the Moers parking guidance system.",
        requestValueDialog: "Which car park?"
    )
    var area: ParkingAreaEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Get free spaces at \(\.$area)")
    }

    func perform() async throws -> some ReturnsValue<Int> & ProvidesDialog {
        if area.isOpen == false { throw CityIntentError.closed }
        guard let free = area.freeSpaces else { throw CityIntentError.noParkingCount }
        return .result(value: free, dialog: IntentDialog(area.availabilityText(free)))
    }
}
