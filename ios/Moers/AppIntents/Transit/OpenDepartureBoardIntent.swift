import AppIntents
import UIKit

struct OpenDepartureBoardIntent: OpenIntent {
    static let title: LocalizedStringResource = "Open Departure Board"
    static let description = IntentDescription(
        "Show live departures and the saved line selection for a stop.",
        categoryName: "Public Transport",
        searchKeywords: ["Timetable", "VRR"]
    )

    @Parameter(title: "Stop", description: "A saved stop or a stop in the VRR network.")
    var target: TransitStopEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Open departures for \(\.$target)")
    }

    func perform() async throws -> some IntentResult {
        try await navigate(to: .departures(target.stop))
        return .result()
    }
}

@available(iOS 26, *)
extension OpenDepartureBoardIntent: UISceneAppIntent {}
