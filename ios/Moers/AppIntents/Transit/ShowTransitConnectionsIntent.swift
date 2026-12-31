import AppIntents
import UIKit

struct ShowTransitConnectionsIntent: AppIntent {
    static let title: LocalizedStringResource = "Show Transit Connections"
    static let description = IntentDescription(
        "Open the trip planner with bus and train connections starting now.",
        categoryName: "Public Transport",
        searchKeywords: ["Timetable", "Trip Planner"]
    )
    @available(iOS 26, *)
    static var supportedModes: IntentModes { .foreground }
    @available(iOS, introduced: 17, obsoleted: 26)
    static var openAppWhenRun: Bool { true }

    @Parameter(title: "From", description: "The stop where your trip starts.")
    var origin: TransitStopEntity

    @Parameter(title: "To", description: "The stop where your trip ends.")
    var destination: TransitStopEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Show connections from \(\.$origin) to \(\.$destination)")
    }

    func perform() async throws -> some IntentResult {
        guard origin.id != destination.id else { throw CityIntentError.sameStop }
        try await navigate(to: .connections(origin.stop, destination.stop))
        return .result()
    }
}

@available(iOS 26, *)
extension ShowTransitConnectionsIntent: UISceneAppIntent {}
