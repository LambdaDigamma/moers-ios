import AppIntents
import UIKit

struct OpenParkingAreaIntent: OpenIntent {
    static let title: LocalizedStringResource = "Open Car Park"
    static let description = IntentDescription(
        "Show the car park, its location and reported occupancy.",
        categoryName: "Parking",
        searchKeywords: ["Parking Garage", "Parking Lot"]
    )

    @Parameter(title: "Car Park", description: "A car park in the Moers parking guidance system.")
    var target: ParkingAreaEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Open \(\.$target)")
    }

    func perform() async throws -> some IntentResult {
        try await navigate(to: .parking(target))
        return .result()
    }
}

@available(iOS 26, *)
extension OpenParkingAreaIntent: UISceneAppIntent {}
