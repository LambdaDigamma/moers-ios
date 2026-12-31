import AppIntents
import Foundation
import GeoToolbox
import ParkingFeature

@available(iOS 26, *)
struct GetSavedParkingLocationIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Saved Parking Location"
    static let description = IntentDescription(
        "Get the location saved with the parking timer. This does not request your current location.",
        categoryName: "Parking",
        searchKeywords: ["Parked Car", "Parking Meter"],
        resultValueName: "Saved Parking Location"
    )
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication

    static var parameterSummary: some ParameterSummary {
        Summary("Get saved parking location")
    }

    @MainActor
    func perform() async throws -> some ReturnsValue<PlaceDescriptor> {
        guard let coordinate = ParkingTimerViewModel.loadCurrentOrNew().savedParkingLocation else {
            throw CityIntentError.noParkingLocation
        }
        return .result(value: PlaceDescriptor(
            representations: [.coordinate(coordinate)],
            commonName: String(localized: "Saved Parking Location")
        ))
    }
}
