import AppIntents

struct FindCityPlacesIntent: AppIntent {
    static let title: LocalizedStringResource = "Find Places in Moers"
    static let description = IntentDescription(
        "Search the city map by name, address, or category.",
        categoryName: "Map",
        searchKeywords: ["Point of Interest", "Address"],
        resultValueName: "Places"
    )

    @Parameter(
        title: "Search",
        description: "Name, address or category of a place.",
        requestValueDialog: "Which place or category are you looking for?"
    )
    var search: String

    @Parameter(title: "Maximum Results", description: "The most items to return.", default: 10, inclusiveRange: (1, 50))
    var limit: Int

    static var parameterSummary: some ParameterSummary {
        Summary("Find places matching \(\.$search)") { \.$limit }
    }

    func perform() async throws -> some ReturnsValue<[CityPlaceEntity]> & ProvidesDialog {
        let places = Array(try await CityPlaceEntity.defaultQuery.entities(matching: search).prefix(limit))
        guard let first = places.first else {
            return .result(value: [], dialog: "No places match your search.")
        }
        return .result(value: places, dialog: "\(first.name), \(first.address)")
    }
}
