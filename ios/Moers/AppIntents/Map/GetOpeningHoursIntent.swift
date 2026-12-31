import AppIntents
import Foundation
import MapFeature

struct GetOpeningHoursIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Opening Hours"
    static let description = IntentDescription(
        "Get the regular hours listed on the city map for a weekday. Holiday hours can differ.",
        categoryName: "Map",
        searchKeywords: ["Business Hours", "Weekday"],
        resultValueName: "Opening Hours"
    )

    @Parameter(title: "City Place", description: "A public place from the city map.", requestValueDialog: "Which place?")
    var place: CityPlaceEntity

    @Parameter(title: "Date", description: "The day to check. Defaults to today in Moers.", kind: .date)
    var date: Date?

    static var parameterSummary: some ParameterSummary {
        Summary("Get opening hours for \(\.$place)") { \.$date }
    }

    func perform() async throws -> some ReturnsValue<String> & ProvidesDialog {
        let weekday = Calendar.moers.component(.weekday, from: date ?? Date())
        guard let row = place.schedule.first(where: { $0.weekday == weekday }) else {
            throw CityIntentError.noOpeningHours
        }
        return .result(value: row.hours, dialog: "The regular hours for \(place.name) on \(row.day) are \(row.hours).")
    }
}
