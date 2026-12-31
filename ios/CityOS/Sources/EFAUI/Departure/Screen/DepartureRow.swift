import EFAAPI
import Foundation

public struct DepartureRow: Identifiable {
    nonisolated public struct ID: Hashable, Sendable {
        let line: String
        let trip: Int?
        let destination: String
        let scheduled: Date?
    }

    public let id: ID
    let type: TransportType
    public let line: String
    public let direction: String
    public let platform: String?
    public let expected: Date?
    public var scheduled: Date? { id.scheduled }
    public let delayMinutes: Int?
    let time: String
    let status: String?
    public let isCancelled: Bool
    let isDelayed: Bool
    public let platformChanged: Bool
    private let planned: String?

    init(departure: DepartureViewModel, now: Date) {
        id = ID(line: departure.lineIdentifier, trip: departure.tripCode, destination: departure.direction, scheduled: departure.time)
        type = departure.transportType
        line = departure.symbol
        direction = TransitName.display(departure.direction.isEmpty ? departure.description : departure.direction)
        isCancelled = departure.isCancelled
        let actual = isCancelled ? nil : departure.actual
        expected = actual ?? departure.time
        delayMinutes = actual != nil && departure.time != nil
            ? TransitFormat.delayMinutes(planned: departure.time, expected: actual) : nil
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
