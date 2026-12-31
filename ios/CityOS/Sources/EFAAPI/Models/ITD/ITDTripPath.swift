import CoreLocation
import Foundation

/// Keep the compact WGS84 string for offline storage. Parse it once during XML or JSON decoding.
nonisolated struct ITDTripPath: Codable, Hashable, Sendable {
    private let string: String?
    let coordinates: [CLLocationCoordinate2D]

    private enum CodingKeys: String, CodingKey {
        case string = "itdCoordinateString"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        string = try container.decodeIfPresent(String.self, forKey: .string)
        coordinates = string?.split(whereSeparator: \.isWhitespace).compactMap { pair in
            let values = pair.split(separator: ",")
            guard values.count == 2, let longitude = Double(values[0]), let latitude = Double(values[1]) else {
                return nil
            }
            let coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
            return CLLocationCoordinate2DIsValid(coordinate) ? coordinate : nil
        } ?? []
    }
}
