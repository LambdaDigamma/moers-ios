import EFAAPI
import Foundation

struct DepartureRow: Identifiable {
    nonisolated struct ID: Hashable {
        let line: String
        let trip: Int?
        let destination: String
        let scheduled: Date?
    }

    let id: ID
    let type: TransportType
    let line: String
    let direction: String
    let platform: String?
    let expected: Date?
    let time: String
    let status: String?
    let isCancelled: Bool
    let isDelayed: Bool
    let platformChanged: Bool
    private let planned: String?

    init(departure: DepartureViewModel, now: Date) {
        id = ID(line: departure.lineIdentifier, trip: departure.tripCode, destination: departure.direction, scheduled: departure.time)
        type = departure.transportType
        line = departure.symbol
        direction = TransitName.display(departure.direction.isEmpty ? departure.description : departure.direction)
        isCancelled = departure.isCancelled
        let actual = isCancelled ? nil : departure.actual
        expected = actual ?? departure.time
        let difference = TransitFormat.delay(planned: departure.time, expected: actual)
        let change = TransitFormat.platform(departure.platform, type: type)
        platformChanged = change != nil && departure.plannedPlatform?.isEmpty == false && departure.platform != departure.plannedPlatform
        if let change, platformChanged {
            platform = String(localized: "Now \(change)", bundle: .module)
        } else {
            platform = change
        }
        time = TransitFormat.time(expected)
        isDelayed = difference != nil
        planned = departure.time.map { String(localized: "Scheduled \(TransitFormat.time($0))", bundle: .module) }
        if isCancelled {
            status = String(localized: "Cancelled", bundle: .module)
        } else if let difference {
            status = difference
        } else if let expected {
            let minutes = Int(ceil(expected.timeIntervalSince(now) / 60))
            if !TransitFormat.calendar.isDate(expected, inSameDayAs: now) {
                status = TransitFormat.day(expected)
            } else if minutes >= 0 && minutes < 60 {
                status = minutes == 0 ? String(localized: "Now", bundle: .module)
                    : String(localized: "in \(TransitFormat.duration(minutes))", bundle: .module)
            } else {
                status = nil
            }
        } else {
            status = nil
        }
    }

    func displayStatus(stale: Bool) -> String? {
        stale && !isCancelled && !isDelayed ? nil : status
    }

    func spoken(stale: Bool = false) -> String {
        [type.localizedName, line, direction, platform, time, displayStatus(stale: stale), isDelayed ? planned : nil]
            .compactMap { $0 }.joined(separator: ", ")
    }
}
