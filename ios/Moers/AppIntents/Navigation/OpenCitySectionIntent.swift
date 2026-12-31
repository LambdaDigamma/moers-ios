import AppIntents
import UIKit

struct OpenCitySectionIntent: OpenIntent {
    static let title: LocalizedStringResource = "Open Section"
    static let description = IntentDescription(
        "Go straight to a section of Mein Moers.",
        categoryName: "General",
        searchKeywords: ["Settings", "Today"]
    )

    @Parameter(title: "Section", description: "The screen to open in Mein Moers.")
    var target: CitySection

    static var parameterSummary: some ParameterSummary {
        Summary("Open \(\.$target)")
    }

    func perform() async throws -> some IntentResult {
        try await navigate(to: .section(target))
        return .result()
    }
}

@available(iOS 26, *)
extension OpenCitySectionIntent: UISceneAppIntent {}
