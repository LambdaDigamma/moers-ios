import AppIntents
import Foundation
import SwiftUI

struct GetNextWasteCollectionIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Next Waste Collection"
    static let description = IntentDescription(
        "Get the next collection day and waste types for your saved street, including today.",
        categoryName: "Waste Collection",
        searchKeywords: ["Pick-up Schedule", "Trash", "Recycling"],
        resultValueName: "Next Collection"
    )

    @Parameter(title: "Waste Type", description: "Leave this empty to include all waste types.")
    var type: WasteKind?

    static var parameterSummary: some ParameterSummary {
        Summary("Get the next waste collection") { \.$type }
    }

    func perform() async throws -> some ReturnsValue<WasteCollectionEntity> & ProvidesDialog & ShowsSnippetView {
        guard let next = try await WasteCollections.load(type: type).first else { throw CityIntentError.noCollection }
        return .result(
            value: next,
            dialog: "\(next.name) will be collected on \(next.day).",
            view: WasteCollectionSnippet(collection: next)
        )
    }
}
