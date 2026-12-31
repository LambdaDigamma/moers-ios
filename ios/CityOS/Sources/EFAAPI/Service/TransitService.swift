import Foundation
import XMLCoder
import ModernNetworking
import CoreLocation

public enum Station {
    public typealias ID = Int
}

public protocol TransitService: AnyObject {
    
    func findTransitLocation(for searchTerm: String, filtering objectFilter: ObjectFilter) async throws -> [TransitLocation]
    
    func departureMonitor(id: Station.ID, lines: [String]) async throws -> DepartureMonitorData
    
    func findTransitLocation(
        for coordinate: CLLocationCoordinate2D,
        filtering objectFilter: ObjectFilter,
        maxNumberOfResults: Int
    ) async throws -> [TransitLocation]
    
    func sendTripRequest(
        origin: String,
        destination: String,
        config: TripRequest.Configuration,
        tripDate: TripDate
    ) async throws -> TripResponse
    
    func geoObject(
        lines: [LineIdentifiable]
    ) async throws -> GeoITDRequest

    func stopSequence(line: String, tripCode: Int, stop: Stop.ID, scheduled: Date) async throws -> TransitStopSequence

    /// Includes the boarding stop and subsequent stops for this particular departure.
    func stopTimes(line: String, tripCode: Int, stop: Stop.ID, scheduled: Date) async throws -> [ITDPoint]
}

public extension TransitService {
    func departureMonitor(id: Station.ID) async throws -> DepartureMonitorData {
        try await departureMonitor(id: id, lines: [])
    }

    func intermediateStops(for leg: ITDPartialRoute) async throws -> [ITDPoint] {
        guard leg.type == "PT", !leg.isCancelled,
              let departure = leg.points.usageDeparture, let arrival = leg.points.usageArrival,
              let date = departure.targetDateTime?.parsedDate ?? departure.dateTime.parsedDate else { return [] }
        let points = try await stopTimes(
            line: leg.meansOfTransport.lineIdentifier, tripCode: leg.meansOfTransport.tc, stop: departure.stopID, scheduled: date
        )
        let remaining = points.dropFirst()
        guard let end = remaining.firstIndex(where: { $0.stopID == arrival.stopID }) else { throw URLError(.cannotParseResponse) }
        return Array(remaining[..<end])
    }
}
