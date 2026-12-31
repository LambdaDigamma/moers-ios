import AppIntents
import UIKit

struct OpenCityPanoramaIntent: AppIntent {
    @available(iOS 26, *)
    static var supportedModes: IntentModes { .foreground }
    @available(iOS, introduced: 17, obsoleted: 26)
    static var openAppWhenRun: Bool { true }

    static let title: LocalizedStringResource = "Show 360° Panorama on Map"
    static let description = IntentDescription(
        "Select a panorama on the city map.",
        categoryName: "Map",
        searchKeywords: ["Panoramic View"]
    )

    @Parameter(title: "360° Panorama", description: "A 360° view in Moers.")
    var target: CityPanoramaEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Show \(\.$target) on the map")
    }

    func perform() async throws -> some IntentResult {
        try await navigate(to: .panorama(target.id))
        return .result()
    }
}

@available(iOS 26, *)
extension OpenCityPanoramaIntent: UISceneAppIntent {}
