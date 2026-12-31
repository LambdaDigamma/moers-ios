import EFAAPI
import Foundation

struct TripSummary {
    let departure: String
    let arrival: String
    let arrivalDay: String?
    let departureDelay: Int
    let arrivalDelay: Int
    let cancelled: Bool
    let times: String
    let day: String?
    let duration: String
    let compactDuration: String
    let transferCount: Int
    var changes: String { TransitFormat.changes(transferCount) }
    var compactChanges: String {
        transferCount == 0 ? changes : String(localized: "\(transferCount) chg.", bundle: .module)
    }
    let status: String?
    let lines: [TripSegment]
    let speech: String
}

extension TripSummary {
    init(route: ITDRoute, reference: Date = Date()) {
        let start = route.isCancelled ? route.targetStartDate : route.realtimeStartDate ?? route.targetStartDate
        let end = route.isCancelled ? route.targetEndDate : route.realtimeEndDate ?? route.targetEndDate
        arrival = TransitFormat.time(end)
        if let end, let start, !TransitFormat.calendar.isDate(start, inSameDayAs: end) {
            arrivalDay = TransitFormat.day(end)
        } else {
            arrivalDay = nil
        }
        departure = TransitFormat.time(start)
        times = "\(departure) → \(arrival)" + (arrivalDay.map { " · \($0)" } ?? "")
        cancelled = route.isCancelled
        departureDelay = TransitFormat.delayMinutes(planned: route.targetStartDate, expected: start)
        arrivalDelay = TransitFormat.delayMinutes(planned: route.targetEndDate, expected: end)
        let overnight = arrivalDay != nil
        day = start.flatMap { !overnight && TransitFormat.calendar.isDate($0, inSameDayAs: reference) ? nil : TransitFormat.day($0) }
        if let start, let end, end >= start {
            let minutes = Int(end.timeIntervalSince(start) / 60)
            duration = TransitFormat.duration(minutes)
            compactDuration = TransitFormat.compactDuration(minutes)
        } else {
            duration = route.publicDuration
            compactDuration = route.publicDuration
        }
        transferCount = route.numberOfChanges
        let legs = route.partialRouteList.partialRoutes
        lines = legs.map { leg in
            let type = leg.meansOfTransport.motType
            return TripSegment(name: type == nil ? TransitFormat.duration(leg.timeMinute) : leg.lineName, type: type, minutes: leg.timeMinute)
        }
        if route.isCancelled {
            status = String(localized: "Cancelled", bundle: .module)
        } else if let delay = TransitFormat.delay(planned: route.targetStartDate, expected: start) {
            status = String(localized: "Departure \(delay)", bundle: .module)
        } else if let delay = TransitFormat.delay(planned: route.targetEndDate, expected: end) {
            status = String(localized: "Arrival \(delay)", bundle: .module)
        } else {
            status = nil
        }
        let itinerary = lines.map { line in
            "\(line.type?.localizedName ?? String(localized: "Walk", bundle: .module)) \(line.name)"
        }.joined(separator: ", ")
        var spokenStatus = status
        if departureDelay != 0, let delay = TransitFormat.delay(planned: route.targetEndDate, expected: end) {
            let arrivalChange = String(localized: "Arrival \(delay)", bundle: .module)
            spokenStatus = [status, arrivalChange].compactMap { $0 }.joined(separator: ", ")
        }
        speech = [day, times, duration, TransitFormat.changes(transferCount), itinerary, spokenStatus].compactMap { $0 }.joined(separator: ", ")
    }
}
