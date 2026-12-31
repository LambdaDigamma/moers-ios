import AppIntents

nonisolated enum CityLinkSource: String, AppEnum {
    case article, event, place, broadcast

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Link Source"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .article: "News Article", .event: "City Event",
        .place: "City Place", .broadcast: "Community Radio Broadcast"
    ]
}
