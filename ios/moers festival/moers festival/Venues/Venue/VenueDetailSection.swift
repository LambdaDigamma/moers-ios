import Foundation

nonisolated enum VenueDetailSection: Hashable, Sendable {
    case summary
    case program(String)
    case information
}
