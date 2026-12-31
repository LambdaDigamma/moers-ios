import AppIntents
import UIKit

@available(iOS 27, *)
@AppIntent(schema: .system.open)
struct AssistantOpenPanoramaIntent: OpenIntent, UISceneAppIntent {
    static let isAssistantOnly = true
    var target: CityPanoramaEntity

    func perform() async throws -> some IntentResult {
        try await navigate(to: .panorama(target.id))
        return .result()
    }
}
