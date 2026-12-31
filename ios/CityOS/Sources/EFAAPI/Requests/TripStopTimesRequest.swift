import Foundation

nonisolated struct TripStopTimesRequest: Codable, Sendable {
    let points: [ITDPoint]

    private enum CodingKeys: String, CodingKey {
        case points = "itdPoint"
    }
}
