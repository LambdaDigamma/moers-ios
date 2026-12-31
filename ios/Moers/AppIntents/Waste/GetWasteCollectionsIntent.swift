import AppIntents
import Foundation

struct GetWasteCollectionsIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Waste Collections"
    static let description = IntentDescription(
        "Get upcoming collections, optionally for a specific day or waste type.",
        categoryName: "Waste Collection",
        searchKeywords: ["Pick-up Schedule", "Trash", "Recycling"],
        resultValueName: "Collection Dates"
    )

    @Parameter(title: "Date", description: "The collection day in Moers local time.", kind: .date)
    var date: Date?

    @Parameter(title: "Waste Type", description: "Leave this empty to include all waste types.")
    var type: WasteKind?

    static var parameterSummary: some ParameterSummary {
        Summary("Get upcoming waste collections") {
            \.$date
            \.$type
        }
    }

    func perform() async throws -> some ReturnsValue<[WasteCollectionEntity]> & ProvidesDialog {
        let days = try await WasteCollections.load(type: type, on: date)
        guard let first = days.first else {
            return .result(value: days, dialog: "No matching waste collections.")
        }
        return .result(value: days, dialog: "\(first.name) will be collected on \(first.day).")
    }
}
