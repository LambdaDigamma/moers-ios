import AppIntents
import Events
import Foundation

struct SetEventFavoriteIntent: SetValueIntent {
    static let title: LocalizedStringResource = "Set Event Favorite"
    static let description = IntentDescription(
        "Add an event to your favorites or remove it.",
        categoryName: "Events",
        searchKeywords: ["Bookmark"]
    )
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    @Parameter(title: "City Event", description: "An upcoming event in Moers.")
    var event: CityEventEntity

    @Parameter(title: "Favorite", description: "Turn on to save the event or off to remove it from favorites.", default: true)
    var value: Bool

    static var parameterSummary: some ParameterSummary {
        Summary("Set favorite for \(\.$event) to \(\.$value)")
    }

    @MainActor
    func perform() async throws -> some ProvidesDialog {
        try Task.checkCancellation()
        EventDetailsViewModel.setLikeStatus(likeStatus: value, for: event.id)
        NotificationCenter.default.post(name: .cityEventFavoritesChanged, object: event.id)
        if value { return .result(dialog: "\(event.name) is in your favorites.") }
        return .result(dialog: "\(event.name) is no longer in your favorites.")
    }
}

extension Notification.Name {
    static let cityEventFavoritesChanged = Notification.Name("cityEventFavoritesChanged")
}
