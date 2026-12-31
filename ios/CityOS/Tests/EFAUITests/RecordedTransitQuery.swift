import EFAAPI

struct RecordedTransitQuery {
    let origin: String
    let destination: String
    let configuration: TripRequest.Configuration
    let date: TripDate
}
