import AppIntents
import CoreLocation
import Events
import GeoToolbox

@available(iOS 26, *)
struct GetCityLocationIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Location in Moers"
    static let description = IntentDescription(
        "Pass a city location to Maps, directions or a travel time action.",
        categoryName: "Map",
        searchKeywords: ["Coordinates", "Directions"],
        resultValueName: "Location"
    )

    @Parameter(
        title: "Location Source",
        description: "A place, car park, fuel station, event, transit stop or panorama.",
        default: .place
    )
    var source: CityLocationSource

    @Parameter(title: "Name", description: "A public place from the city map.")
    var place: CityPlaceEntity?

    @Parameter(title: "Name", description: "A car park in the Moers parking guidance system.")
    var parking: ParkingAreaEntity?

    @Parameter(title: "Name", description: "A station within 10 km of Moers city center.")
    var station: FuelStationEntity?

    @Parameter(title: "Name", description: "An upcoming event in Moers.")
    var event: CityEventEntity?

    @Parameter(title: "Name", description: "A saved stop or a stop in the VRR network.")
    var stop: TransitStopEntity?

    @Parameter(title: "Name", description: "A 360° view in Moers.")
    var panorama: CityPanoramaEntity?

    // A union parameter shows an empty case picker in Shortcuts on iOS 27.3.
    // Ask only for the entity of the selected type, even after the user changes it.
    static var parameterSummary: some ParameterSummary {
        Switch(\.$source) {
            Case(.parking) { Summary("Get location of \(\.$source) \(\.$parking)") }
            Case(.station) { Summary("Get location of \(\.$source) \(\.$station)") }
            Case(.event) { Summary("Get location of \(\.$source) \(\.$event)") }
            Case(.stop) { Summary("Get location of \(\.$source) \(\.$stop)") }
            Case(.panorama) { Summary("Get location of \(\.$source) \(\.$panorama)") }
            DefaultCase { Summary("Get location of \(\.$source) \(\.$place)") }
        }
    }

    func perform() async throws -> some ReturnsValue<PlaceDescriptor> {
        .result(value: try location())
    }

    private func location() throws -> PlaceDescriptor {
        switch source {
        case .place:
            let place = try selection($place)
            let coordinate = CLLocationCoordinate2D(latitude: place.latitude, longitude: place.longitude)
            return try descriptor(place.name, coordinate: coordinate, address: place.address)
        case .parking:
            let area = try selection($parking)
            guard let lat = area.latitude, let lng = area.longitude else { throw CityIntentError.noLocation }
            return try descriptor(area.name, coordinate: .init(latitude: lat, longitude: lng))
        case .station:
            let station = try selection($station)
            let coordinate = CLLocationCoordinate2D(latitude: station.latitude, longitude: station.longitude)
            return try descriptor(station.name, coordinate: coordinate, address: station.address)
        case .event:
            let event = try selection($event)
            let extras = event.event.extras
            let venue = event.event.place
            let coordinate = extras?.coordinate ?? venue.map { CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lng) }
            let street = [extras?.street ?? venue?.streetName, extras?.houseNumber ?? venue?.streetNumber]
                .compactMap { $0 }.joined(separator: " ")
            let city = [extras?.postcode ?? venue?.postalCode, extras?.place ?? venue?.postalTown]
                .compactMap { $0 }.joined(separator: " ")
            let address = street.isEmpty ? nil : [street, city].filter { !$0.isEmpty }.joined(separator: ", ")
            return try descriptor(event.venue ?? event.name, coordinate: coordinate, address: address)
        case .stop:
            let stop = try selection($stop)
            return try descriptor(stop.name, coordinate: stop.stop.coordinates)
        case .panorama:
            let panorama = try selection($panorama)
            return try descriptor(panorama.name, coordinate: .init(latitude: panorama.latitude, longitude: panorama.longitude))
        }
    }

    private func descriptor(_ name: String, coordinate: CLLocationCoordinate2D?, address: String? = nil) throws -> PlaceDescriptor {
        var representations: [PlaceDescriptor.PlaceRepresentation] = []
        if let coordinate, CLLocationCoordinate2DIsValid(coordinate), coordinate.latitude != 0 || coordinate.longitude != 0 {
            representations.append(.coordinate(coordinate))
        }
        if let address, !address.isEmpty { representations.append(.address(address)) }
        guard !representations.isEmpty else { throw CityIntentError.noLocation }
        return PlaceDescriptor(representations: representations, commonName: name)
    }
}
