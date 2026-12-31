import AppIntents
import Foundation

struct FindAvailableParkingIntent: AppIntent {
    static let title: LocalizedStringResource = "Find Available Parking"
    static let description = IntentDescription(
        "List open car parks with reported free spaces, starting with the most spaces.",
        categoryName: "Parking",
        searchKeywords: ["Parking Garage", "Parking Lot"],
        resultValueName: "Available Car Parks"
    )

    static var parameterSummary: some ParameterSummary {
        Summary("Find available parking")
    }

    func perform() async throws -> some ReturnsValue<[ParkingAreaEntity]> & ProvidesDialog {
        let areas = try await ParkingAreaEntity.defaultQuery.allEntities()
        let available = areas.filter { ($0.freeSpaces ?? 0) > 0 }.sorted {
            if $0.freeSpaces == $1.freeSpaces { return $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            return ($0.freeSpaces ?? 0) > ($1.freeSpaces ?? 0)
        }
        guard let best = available.first, let free = best.freeSpaces else {
            return .result(value: available, dialog: "No car parks are reporting free spaces.")
        }
        return .result(value: available, dialog: IntentDialog(best.availabilityText(free)))
    }
}
