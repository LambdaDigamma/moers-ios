import Events
import Foundation

/// A dated event appears in exactly one calendar section. The unfiltered view also has a photo carousel.
nonisolated struct EventOverview {
    let events: [Event]
    private let searchIndex: [Event.ID: String]

    init(_ events: [Event]) {
        self.events = Event.unique(events).sorted { first, second in
            if first.startDate == second.startDate {
                return first.name.localizedStandardCompare(second.name) == .orderedAscending
            }
            return (first.startDate ?? .distantFuture) < (second.startDate ?? .distantFuture)
        }
        searchIndex = Dictionary(uniqueKeysWithValues: self.events.map { ($0.id, EventFormatter.searchableText(for: $0)) })
    }

    func sections(
        filter: EventFilter, searchText: String, calendar: Calendar, now: Date
    ) -> [(EventSection, [Event])] {
        let today = calendar.startOfDay(for: now)
        let query = EventSearchTextNormalizer().normalize(searchText).split(whereSeparator: \.isWhitespace).map(String.init)
        let matches = events.filter { event in
            guard let start = event.startDate,
                  start.timeIntervalSinceReferenceDate >= today.timeIntervalSinceReferenceDate || (event.endDate ?? start) > today,
                  filter.matches(event, calendar: calendar, now: now) else { return false }
            return query.allSatisfy { searchIndex[event.id]?.contains($0) == true }
        }

        var sections: [(EventSection, [Event])] = []
        if filter.isEmpty, searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let photos = spotlightEvents(from: matches)
            if !photos.isEmpty { sections.append((.spotlights, photos)) }
        }
        let dated = matches.filter(\.showsDateComponent)
        let current = dated.filter { EventFormatter.overlapsToday($0, calendar: calendar, now: now) }
        let tomorrow = dated.filter {
            !EventFormatter.overlapsToday($0, calendar: calendar, now: now)
            && EventFormatter.overlapsDay($0, dayOffset: 1, calendar: calendar, now: now)
        }
        let upcoming = dated.filter { EventFormatter.isNextDaysEvent($0, calendar: calendar, now: now) }
        if !current.isEmpty { sections.append((.today, current)) }
        if !tomorrow.isEmpty { sections.append((.tomorrow, tomorrow)) }
        if !upcoming.isEmpty { sections.append((.nextDays, upcoming)) }

        let later = dated.filter { EventFormatter.isFutureEvent($0, calendar: calendar, now: now) }
        let months = Dictionary(grouping: later) { event in
            calendar.dateInterval(of: .month, for: event.startDate ?? now)?.start ?? now
        }
        for month in months.keys.sorted() {
            let title = EventPresentation.dateString(month, template: "yMMMM", calendar: calendar)
            sections.append((.month(title), months[month] ?? []))
        }
        // A date in a section title would reveal a hidden schedule, even without a date on the row.
        let undated = matches.filter { !$0.showsDateComponent }
        if !undated.isEmpty { sections.append((.undated, undated)) }
        return sections
    }

    private func spotlightEvents(from events: [Event]) -> [Event] {
        // A series can use the same poster for several dates. Keep every date in the calendar.
        var photos = Set<URL>()
        var spotlight: [Event] = []
        for event in events {
            guard let image = event.image, photos.insert(image).inserted else { continue }
            spotlight.append(event)
            if spotlight.count == 6 { break }
        }
        return spotlight
    }
}
