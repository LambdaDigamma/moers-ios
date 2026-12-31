import AppIntents
import Foundation

struct FindCityEventsIntent: AppIntent {
    static let title: LocalizedStringResource = "Find City Events"
    static let description = IntentDescription(
        "Search upcoming events by name, venue, or organizer.",
        categoryName: "Events",
        searchKeywords: ["Event Calendar", "Free Admission"],
        resultValueName: "Events"
    )

    @Parameter(title: "Period", description: "Limit events to a period in Moers local time.", default: .all)
    var period: EventDateScope

    @Parameter(title: "Date", description: "Choose a specific day in Moers instead of a period.", kind: .date)
    var date: Date?

    @Parameter(title: "Search", description: "Event name, venue or organizer.")
    var search: String?

    @Parameter(
        title: "Free Admission Only",
        description: "Only include events with confirmed free admission.",
        default: false
    )
    var freeOnly: Bool

    @Parameter(title: "Favorites Only", description: "Only include events saved as favorites in Mein Moers.", default: false)
    var favoritesOnly: Bool

    @Parameter(title: "Maximum Results", description: "The most items to return.", default: 10, inclusiveRange: (1, 50))
    var limit: Int

    static var parameterSummary: some ParameterSummary {
        When(\.$date, .hasAnyValue) {
            Summary("Find events on \(\.$date)") {
                \.$search
                \.$freeOnly
                \.$favoritesOnly
                \.$limit
            }
        } otherwise: {
            Summary("Find events for \(\.$period)") {
                \.$date
                \.$search
                \.$freeOnly
                \.$favoritesOnly
                \.$limit
            }
        }
    }

    func perform() async throws -> some ReturnsValue<[CityEventEntity]> & ProvidesDialog {
        let query = CityEventEntity.defaultQuery
        let events = try await query.load()
        let scope = date == nil ? period : EventDateScope.today
        let filter = EventFilter(dateScope: scope, onlyFree: freeOnly, onlyFavorites: favoritesOnly)
        let now = date ?? Date()
        let matches = events.lazy.filter { item in
            (scope == .all || item.date != nil)
                && filter.matches(item.event, calendar: Calendar.moers, now: now)
                && query.matches(item, text: search ?? "")
        }
        let results = Array(matches.prefix(limit))
        guard let first = results.first else {
            return .result(value: results, dialog: "No events match your search.")
        }
        return .result(value: results, dialog: "\(first.name). \(first.summary)")
    }
}
