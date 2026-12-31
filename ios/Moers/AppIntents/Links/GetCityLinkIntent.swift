import AppIntents
import Foundation

/// Return a URL directly so a following action does not need to extract a link from the entity's text.
struct GetCityLinkIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Web Link"
    static let description = IntentDescription(
        "Get the link to an article, event, city place or radio broadcast without opening it.",
        categoryName: "General",
        searchKeywords: ["URL", "Website"],
        resultValueName: "Web Link"
    )

    @Parameter(title: "Link Source", description: "The type of item to share.", default: .article)
    var source: CityLinkSource

    @Parameter(title: "Headline", description: "An article from the local news feed.")
    var article: LocalNewsEntity?

    @Parameter(title: "Name", description: "An upcoming event in Moers.")
    var event: CityEventEntity?

    @Parameter(title: "Name", description: "A public place from the city map.")
    var place: CityPlaceEntity?

    @Parameter(title: "Broadcast Title", description: "A current or upcoming broadcast on Radio K.W.")
    var broadcast: RadioBroadcastEntity?

    static var parameterSummary: some ParameterSummary {
        Switch(\.$source) {
            Case(.event) { Summary("Get link for \(\.$source) \(\.$event)") }
            Case(.place) { Summary("Get link for \(\.$source) \(\.$place)") }
            Case(.broadcast) { Summary("Get link for \(\.$source) \(\.$broadcast)") }
            DefaultCase { Summary("Get link for \(\.$source) \(\.$article)") }
        }
    }

    func perform() async throws -> some ReturnsValue<URL> {
        let link: URL? = switch source {
        case .article: try selection($article).link
        case .event: try selection($event).link
        case .place: try selection($place).website
        case .broadcast: try selection($broadcast).website
        }
        guard let link, link.isCityWebLink else { throw CityIntentError.noWebLink }
        return .result(value: link)
    }
}
