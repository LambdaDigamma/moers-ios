import CoreLocation
import Foundation

/// Stops and geometry for a particular departure, starting at the selected stop.
nonisolated public struct TransitStopSequence: Codable, Sendable {
    private let sequence: TripStopTimesRequest
    private let path: ITDTripPath?

    public var stops: [ITDPoint] { sequence.points.stationVisits }
    public var coordinates: [CLLocationCoordinate2D] { path?.coordinates ?? [] }

    private enum CodingKeys: String, CodingKey {
        case sequence = "stopSeq"
        case path = "itdPathCoordinates"
    }
}
