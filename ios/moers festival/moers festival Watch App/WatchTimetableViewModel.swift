import Combine
import FestivalAPI
import Foundation

@MainActor
final class WatchTimetableViewModel: ObservableObject {
    @Published private var eventsByDay: [Date: [WatchEvent]] = [:]
    @Published private(set) var selectedDate = Calendar.current.startOfDay(for: .now)
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    private let api = FestivalAPI(serverURL: FestivalServer.production, cache: .shared)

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
            let calendar = Calendar.autoupdatingCurrent
            var grouped: [Date: [WatchEvent]] = [:]
            for event in events {
                guard let start = event.startDate, event.scheduleDisplay != .hidden else { continue }
                let day = calendar.startOfDay(for: start)
                let groupDay = calendar.component(.hour, from: start) < 6
                    ? calendar.date(byAdding: .day, value: -1, to: day) ?? day
                    : day
                grouped[groupDay, default: []].append(WatchEvent(programEvent: event, locationName: event.venueId.flatMap { names[$0] }))
            }
            eventsByDay = grouped.mapValues { $0.sorted { ($0.startDate ?? .distantFuture, $0.id) < ($1.startDate ?? .distantFuture, $1.id) } }
            if eventsByDay[selectedDate] == nil, let first = dates.first { selectedDate = first }
            errorMessage = nil
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
