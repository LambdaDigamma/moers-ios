import AppIntents
import UIKit

@available(iOS 27, *)
@AppIntent(schema: .system.searchInApp)
struct AssistantSearchMapIntent: ShowInAppSearchResultsIntent, UISceneAppIntent {
    static let isAssistantOnly = true
    static let searchScopes: [StringSearchScope] = [.general]
    var criteria: StringSearchCriteria

    func perform() async throws -> some IntentResult {
        try await navigate(to: .searchMap(criteria.term))
        return .result()
    }
}
