import Events

nonisolated enum VenueDetailItem: Hashable, Sendable {
    case summary
    case directions
    case event(Event.ID)
    case information
}
