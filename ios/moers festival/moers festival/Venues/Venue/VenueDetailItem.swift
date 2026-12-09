import Events

nonisolated enum VenueDetailItem: Hashable, Sendable {
    case picture
    case actions
    case ribbon
    case event(Event.ID)
    case address
    case coordinates
    case phone
    case website
    case openInMaps
}
