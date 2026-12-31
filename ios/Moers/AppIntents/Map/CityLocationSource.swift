import AppIntents

nonisolated enum CityLocationSource: String, AppEnum {
    case place, parking, station, event, stop, panorama

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Location Source"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .place: "City Place", .parking: "Car Park", .station: "Fuel Station",
        .event: "City Event", .stop: "Transit Stop", .panorama: "360° Panorama"
    ]
}
