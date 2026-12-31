import AppIntents

nonisolated enum CitySection: String, AppEnum {
    case dashboard, waste, parking, parkingTimer, fuel, news, map, events, transport, radio, addPlace, settings, shortcuts, about

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Section"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .dashboard: "Today",
        .waste: "Waste Collection",
        .parking: "Parking",
        .parkingTimer: "Parking Meter",
        .fuel: "Fuel Prices",
        .news: "News",
        .map: "Map",
        .events: "Events",
        .transport: "Public Transport",
        .radio: "Community Radio",
        .addPlace: "Add a Place",
        .settings: "Settings",
        .shortcuts: "Siri & Shortcuts",
        .about: "About"
    ]
}
