import Combine
import FestivalAPI
import Foundation

@MainActor
final class WatchTimetableViewModel: ObservableObject {
    @Published private var eventsByDay: [Date: [WatchEvent]] = [:]
    @Published private(set) var selectedDate = Calendar.current.startOfDay(for: .now)
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    private let api: FestivalAPI

    init(api: FestivalAPI = FestivalAPI(serverURL: FestivalServer.production, cache: .shared)) {
        self.api = api
    }

    var dates: [Date] { eventsByDay.keys.sorted() }
    var eventsForSelectedDay: [WatchEvent] { eventsByDay[selectedDate] ?? [] }

    func selectDate(_ date: Date) {
        selectedDate = date
    }

    func load(revalidating: Bool = false) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let client = api.client(revalidating: revalidating)
            async let loadedEvents = client.festival_v2_events_index().ok.body.json.data
            async let loadedVenues = client.festival_v2_venues_index().ok.body.json.data
            let (events, venues) = try await (loadedEvents, loadedVenues)
            let names = Dictionary(venues.map { ($0.id, $0.name) }, uniquingKeysWith: { _, last in last })
            let mappedEvents = events.map { event in
                WatchEvent(programEvent: event, locationName: event.venueId.flatMap { names[$0] })
            }
            groupByFestivalDay(mappedEvents)
            errorMessage = nil
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func groupByFestivalDay(_ events: [WatchEvent]) {
        let calendar = Calendar.autoupdatingCurrent
        var grouped: [Date: [WatchEvent]] = [:]
        let scheduledEvents = events.compactMap { event in
            event.startDate.map { (start: $0, event: event) }
        }.sorted { ($0.start, $0.event.id) < ($1.start, $1.event.id) }

        for (start, event) in scheduledEvents {
            let day = calendar.startOfDay(for: start)
            // The main festival timetable counts events before 6 a.m. on the previous day.
            let festivalDay = calendar.component(.hour, from: start) < 6
                ? calendar.date(byAdding: .day, value: -1, to: day) ?? day
                : day
            grouped[festivalDay, default: []].append(event)
        }
        eventsByDay = grouped
        if eventsByDay[selectedDate] == nil, let first = dates.first {
            selectedDate = first
        }
    }
}
