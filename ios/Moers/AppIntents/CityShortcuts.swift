import AppIntents

struct CityShortcuts: AppShortcutsProvider {
    static let shortcutTileColor: ShortcutTileColor = .yellow

    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: GetNextWasteCollectionIntent(),
            phrases: [
                "When is the next waste collection in \(.applicationName)",
                "Check \(\.$type) collection in \(.applicationName)"
            ],
            shortTitle: "Next Collection",
            systemImageName: "trash.fill"
        )
        AppShortcut(
            intent: FindAvailableParkingIntent(),
            phrases: ["Find parking with \(.applicationName)"],
            shortTitle: "Find Parking",
            systemImageName: "parkingsign.circle.fill"
        )
        AppShortcut(
            intent: FindCityEventsIntent(),
            phrases: ["Find events with \(.applicationName)"],
            shortTitle: "Upcoming Events",
            systemImageName: "calendar"
        )
        AppShortcut(
            intent: GetDeparturesIntent(),
            phrases: ["Check departures with \(.applicationName)"],
            shortTitle: "Departures",
            systemImageName: "bus.fill"
        )
        AppShortcut(
            intent: FindTransitConnectionsIntent(),
            phrases: ["Find a connection with \(.applicationName)"],
            shortTitle: "Transit Connections",
            systemImageName: "tram.fill"
        )
        AppShortcut(
            intent: FindFuelPricesIntent(),
            phrases: [
                "Compare fuel prices with \(.applicationName)",
                "Find cheap \(\.$grade) with \(.applicationName)"
            ],
            shortTitle: "Fuel Prices",
            systemImageName: "fuelpump.fill"
        )
        AppShortcut(
            intent: FindCityPlacesIntent(),
            phrases: ["Find a place with \(.applicationName)"],
            shortTitle: "Find Places",
            systemImageName: "mappin.circle.fill"
        )
        AppShortcut(
            intent: GetLocalNewsIntent(),
            phrases: ["Read the headlines from \(.applicationName)"],
            shortTitle: "Local News",
            systemImageName: "newspaper.fill"
        )
        AppShortcut(
            intent: GetCommunityRadioIntent(),
            phrases: ["Check the radio schedule in \(.applicationName)"],
            shortTitle: "Community Radio",
            systemImageName: "radio.fill"
        )
        AppShortcut(
            intent: OpenCitySectionIntent(),
            phrases: ["Open \(\.$target) in \(.applicationName)"],
            shortTitle: "Open Section",
            systemImageName: "square.grid.2x2.fill"
        )
    }
}
