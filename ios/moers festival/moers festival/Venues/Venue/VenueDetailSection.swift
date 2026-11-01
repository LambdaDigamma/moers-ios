import Foundation

nonisolated enum VenueDetailSection: Hashable, Sendable {
    case header
    case program(String)
    case details
}
