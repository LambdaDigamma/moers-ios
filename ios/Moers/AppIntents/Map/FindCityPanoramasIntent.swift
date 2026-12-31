import AppIntents
import Foundation

struct FindCityPanoramasIntent: AppIntent {
    static let title: LocalizedStringResource = "Get 360° Panoramas"
    static let description = IntentDescription(
        "Find a panorama by name or get all panoramas on the city map.",
        categoryName: "Map",
        searchKeywords: ["Panoramic View"],
        resultValueName: "360° Panoramas"
    )

    @Parameter(title: "Search", description: "Part of the panorama name.")
    var search: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Get 360° panoramas") { \.$search }
    }

    func perform() async throws -> some ReturnsValue<[CityPanoramaEntity]> & ProvidesDialog {
        let query = CityPanoramaEntity.defaultQuery
        let term = search?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let panoramas = if term.isEmpty { try await query.load() } else { try await query.entities(matching: term) }
        guard !panoramas.isEmpty else { return .result(value: panoramas, dialog: "No matching panoramas found.") }
        let names = panoramas.prefix(3).map(\.name).formatted(.list(type: .and))
        return .result(value: panoramas, dialog: "\(names)")
    }
}
