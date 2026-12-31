import AppIntents
import EFAAPI
import EFAUI
import FactoryKit
import Foundation

struct GetDeparturesIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Departures"
    static let description = IntentDescription(
        "Get the next bus and train departures. Saved boards use your selected lines.",
        categoryName: "Public Transport",
        searchKeywords: ["Timetable", "VRR", "Delay"],
        resultValueName: "Departures"
    )

    @Parameter(
        title: "Stop",
        description: "A saved stop or a stop in the VRR network.",
        requestValueDialog: "Which stop are you leaving from?"
    )
    var stop: TransitStopEntity

    @Parameter(title: "Maximum Results", description: "The most items to return.", default: 5, inclusiveRange: (1, 25))
    var limit: Int

    static var parameterSummary: some ParameterSummary {
        Summary("Get the next departures from \(\.$stop)") { \.$limit }
    }

    @MainActor
    func perform() async throws -> some ReturnsValue<[TransitDepartureEntity]> & ProvidesDialog {
        let boards = SavedDepartureBoards(service: Container.shared.transitService())
        let rows = try await CityIntentError.loading { try await boards.departures(at: stop.stop) }
        let now = Date()
        let departures = rows.compactMap { TransitDepartureEntity($0, at: stop, now: now) }
        guard let next = departures.first else {
            return .result(value: [], dialog: "No upcoming departures at \(stop.name).")
        }
        let time = next.departure.formatted(date: .omitted, time: .shortened)
        return .result(value: Array(departures.prefix(limit)), dialog: "\(next.line) to \(next.direction) leaves at \(time).")
    }
}
