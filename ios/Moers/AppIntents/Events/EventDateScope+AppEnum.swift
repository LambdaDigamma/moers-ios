import AppIntents

extension EventDateScope: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Event Period"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .all: "Upcoming",
        .today: "Today",
        .tomorrow: "Tomorrow",
        .nextSevenDays: "Next Seven Days",
        .weekend: "Weekends"
    ]
}
