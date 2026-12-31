import EFAAPI

struct TripSegment: Equatable {
    let name: String
    let type: TransportType?
    let minutes: Int
}
