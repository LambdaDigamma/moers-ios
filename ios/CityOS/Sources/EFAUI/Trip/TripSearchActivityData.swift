import EFAAPI
import Foundation

public struct TripSearchActivityData: Codable {
    public let origin: String
    public let destination: String
    public let originID: StatelessIdentifier
    public let destinationID: StatelessIdentifier

    public init(origin: String, destination: String, originID: StatelessIdentifier, destinationID: StatelessIdentifier) {
        self.origin = origin
        self.destination = destination
        self.originID = originID
        self.destinationID = destinationID
    }
}
