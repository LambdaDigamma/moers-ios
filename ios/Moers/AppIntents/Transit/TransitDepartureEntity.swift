import AppIntents
import CoreTransferable
import EFAUI
import Foundation

struct TransitDepartureEntity: TransientAppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Departure"

    @Property(title: "Stop", description: "Stop where the service departs.") var stop: TransitStopEntity
    @Property(title: "Line", description: "Bus or train line number or name.") var line: String
    @Property(title: "Direction", description: "Destination displayed on the vehicle.") var direction: String
    @Property(title: "Departure Time", description: "Expected departure, or scheduled departure if live data is unavailable.")
    var departure: Date
    @Property(title: "Scheduled Departure", description: "Original departure time in the timetable.") var scheduled: Date?
    @Property(title: "Delay in Minutes", description: "Minutes late. Negative means early. Empty if live data is unavailable.")
    var delayMinutes: Int?
    @Property(title: "Platform", description: "Current platform or bus bay.") var platform: String?
    @Property(title: "Platform Changed", description: "Whether the reported platform differs from the timetable.")
    var platformChanged: Bool

    init() {}

    @MainActor
    init?(_ row: DepartureRow, at stop: TransitStopEntity, now: Date) {
        guard !row.isCancelled, let departure = row.expected,
              departure >= now || Calendar.current.isDate(departure, equalTo: now, toGranularity: .minute) else { return nil }
        self.stop = stop
        self.line = row.line
        self.direction = row.direction
        self.departure = departure
        self.scheduled = row.scheduled
        self.delayMinutes = row.delayMinutes
        self.platform = row.platform
        self.platformChanged = row.platformChanged
    }

    var displayRepresentation: DisplayRepresentation {
        let time = departure.formatted(date: .omitted, time: .shortened)
        let detail = [time, platform].compactMap { $0 }.joined(separator: " · ")
        return DisplayRepresentation(title: "\(line) → \(direction)", subtitle: "\(detail)", image: .init(systemName: "bus"))
    }
}

extension TransitDepartureEntity: Transferable {
    nonisolated static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation { (departure: Self) in
            let time = departure.departure.formatted(date: .abbreviated, time: .shortened)
            return [departure.stop.name, "\(departure.line) → \(departure.direction)", time, departure.platform]
                .compactMap { $0 }.joined(separator: " · ")
        }
    }
}
