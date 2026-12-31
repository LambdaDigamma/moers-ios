import Foundation

nonisolated struct TripStopTimesResponse: BaseModel, Sendable {
    let request: TripStopTimesRequest

    private enum CodingKeys: String, CodingKey {
        case request = "itdTripStopTimesRequest"
    }
}
