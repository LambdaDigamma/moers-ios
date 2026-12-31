import AppIntents
import CoreTransferable
import Events
import Foundation
import UniformTypeIdentifiers

struct CityEventEntity: AppEntity {
    static let defaultQuery = CityEventQuery()
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "City Event", synonyms: ["Event"])

    let id: Int
    let event: Event
    @Property(title: "Name", description: "Published event title.") var name: String
    @Property(title: "Event Summary", description: "Short introduction from the organizer.") var overview: String?
    @Property(title: "Mein Moers Link", description: "Link to this event in Mein Moers.") var link: URL?
    @Property(title: "Calendar Link", description: "Published link to the calendar entry.") var calendarLink: URL?
    @Property(title: "Online Event", description: "Whether the event takes place online.") var isOnline: Bool
    @Property(title: "Venue", description: "Venue and town as listed by the organizer.") var venue: String?
    @Property(title: "Organizer", description: "Person or organization hosting the event.") var organizer: String?
    @Property(title: "Category", description: "Event category, such as music or theater.") var category: String?
    @Property(title: "Date", description: "First day of the event in Moers, without a time.") var date: Date?
    @Property(title: "Start Time", description: "Published start time. Empty for date-only events.") var start: Date?
    @Property(title: "End Time", description: "Published end time. Empty for an open-ended event.") var end: Date?
    @Property(title: "Free Admission", description: "Whether admission is free, if the organizer has specified a price policy.")
    var isFree: Bool?
    @Property(title: "Website", description: "Web page with event details.") var website: URL?

    init(_ event: Event) {
        self.event = event
        self.id = event.id
        self.name = event.name
        self.link = URL(string: "https://moers.app/events/\(event.id)")
        self.overview = EventPresentation.editorialSubtitle(for: event)?
            .replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        self.isOnline = event.isOnline
        self.calendarLink = event.showsDateComponent
            ? event.calendarURL.flatMap(URL.init(string:)).flatMap { $0.isCityWebLink ? $0 : nil }
            : nil
        self.venue = EventFormatter.location(for: event)
        self.organizer = EventFormatter.organizer(for: event)
        self.category = event.category
        self.isFree = event.extras?.isFree
        self.website = [event.url.flatMap(URL.init(string:)), event.web].compactMap { $0 }.first { $0.isCityWebLink }
        // Some organizers publish just the date, or no schedule at all.
        self.date = event.showsDateComponent ? event.startDate.map { Calendar.moers.startOfDay(for: $0) } : nil
        self.start = event.showsDateComponent && event.showsTimeComponent ? event.startDate : nil
        self.end = event.showsDateComponent && event.showsTimeComponent && !event.isOpenEnd ? event.endDate : nil
    }

    var summary: String {
        var published = event
        published.endDate = end
        return [EventFormatter.dateRange(for: published, calendar: Calendar.moers), venue]
            .compactMap { $0 }.joined(separator: " · ")
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(summary)", image: .init(systemName: "calendar"))
    }
}

extension CityEventEntity: Transferable {
    nonisolated static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation { (event: Self) in
            [event.name, event.summary, (event.link ?? event.website)?.absoluteString]
                .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "\n")
        }
        DataRepresentation(exportedContentType: .url) { (event: Self) in
            guard let link = event.link else { throw URLError(.badURL) }
            return link.dataRepresentation
        }
        DataRepresentation(exportedContentType: .calendarEvent) { (event: Self) in
            guard let data = event.calendarFileData else { throw CityIntentError.noCalendarFile }
            return data
        }
        .exportingCondition { $0.calendarFileData != nil }
    }
}
