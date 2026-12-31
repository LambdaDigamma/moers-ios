import AppIntents
import EFAAPI
import FactoryKit
import Foundation

struct FindTransitConnectionsIntent: AppIntent {
    static let title: LocalizedStringResource = "Find Transit Connections"
    static let description = IntentDescription(
        "Find bus and train connections between two stops. If you omit the time, the trip starts now.",
        categoryName: "Public Transport",
        searchKeywords: ["VRR", "Trip Planner"],
        resultValueName: "Transit Connections"
    )

    @Parameter(
        title: "From",
        description: "The stop where your trip starts.",
        requestValueDialog: "Which stop are you leaving from?"
    )
    var origin: TransitStopEntity

    @Parameter(title: "To", description: "The stop where your trip ends.", requestValueDialog: "Where are you going?")
    var destination: TransitStopEntity

    @Parameter(title: "Leave After", description: "The earliest departure date and time.")
    var departure: Date?

    static var parameterSummary: some ParameterSummary {
        Summary("Find connections from \(\.$origin) to \(\.$destination)") { \.$departure }
    }

    @MainActor
    func perform() async throws -> some ReturnsValue<[TransitConnectionEntity]> & ProvidesDialog {
        guard origin.id != destination.id else { throw CityIntentError.sameStop }
        let start = departure ?? Date()
        let routes = try await CityIntentError.loading {
            try await Container.shared.transitService().sendTripRequest(
                origin: String(origin.id), destination: String(destination.id),
                config: .init(), tripDate: .departure(start)
            ).tripRequest.itinerary.safeRoutes
        }
        let connections = routes.compactMap { TransitConnectionEntity($0, from: origin, to: destination) }
        guard let first = connections.first else {
            return .result(value: [], dialog: "No connections found between these stops.")
        }
        let leaves = first.departure.formatted(date: .omitted, time: .shortened)
        let arrives = first.arrival.formatted(date: .omitted, time: .shortened)
        return .result(value: connections, dialog: "Leave \(origin.name) at \(leaves) and arrive at \(destination.name) at \(arrives).")
    }
}
