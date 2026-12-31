import AppIntents
import UniformTypeIdentifiers

struct GetEventCalendarFileIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Event Calendar File"
    static let description = IntentDescription(
        "Get the iCalendar file supplied with a city event to save or share it.",
        categoryName: "Events",
        searchKeywords: ["iCalendar", "ICS"],
        resultValueName: "Calendar File"
    )

    @Parameter(title: "City Event", description: "An upcoming event in Moers.")
    var event: CityEventEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Get calendar file for \(\.$event)")
    }

    func perform() async throws -> some ReturnsValue<IntentFile> {
        guard let data = event.calendarFileData else { throw CityIntentError.noCalendarFile }
        return .result(value: IntentFile(
            data: data, filename: "Mein-Moers-\(event.id).ics", type: .calendarEvent
        ))
    }
}
