import AppIntents
import EFAAPI
import EFAUI
import FactoryKit
import Foundation

struct FindTransitStopsIntent: AppIntent {
    static let title: LocalizedStringResource = "Find Transit Stops"
    static let description = IntentDescription(
        "Find a bus or train stop by name. Leave the search empty for saved and common stops.",
        categoryName: "Public Transport",
        searchKeywords: ["VRR", "Train Station"],
        resultValueName: "Transit Stops"
    )

    @Parameter(title: "Stop Name", description: "A bus stop or train station in the VRR network.")
    var name: String?

    @Parameter(title: "Saved Stops Only", description: "Only include stops on your departure boards.", default: false)
    var savedOnly: Bool

    static var parameterSummary: some ParameterSummary {
        Summary("Find transit stops") {
            \.$name
            \.$savedOnly
        }
    }

    @MainActor
    func perform() async throws -> some ReturnsValue<[TransitStopEntity]> & ProvidesDialog {
        let term = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let stops: [TransitStopEntity]
        if savedOnly {
            let saved = SavedDepartureBoards(service: Container.shared.transitService()).savedStops
            stops = saved.compactMap(TransitStopEntity.init).filter { term.isEmpty || $0.name.localizedStandardContains(term) }
        } else {
            stops = try await TransitStopEntity.defaultQuery.entities(matching: term)
        }
        guard !stops.isEmpty else { return .result(value: stops, dialog: "No matching stops found.") }
        let names = stops.prefix(3).map(\.name).formatted(.list(type: .and))
        return .result(value: stops, dialog: "\(names)")
    }
}
