import AppIntents
import Core
import MapFeature
import UIKit

@MainActor
enum CityMapIntents {
    static func configureDetail(for location: Location, detail: UIViewController, userInitiated: Bool) {
        let donate = userInitiated && !LaunchArgumentsHandler.usesStaticServices
        if let entry = location as? Entry, let place = CityPlaceEntity(entry) {
            if #available(iOS 18.4, *) {
                detail.view.appEntityIdentifier = EntityIdentifier(for: CityPlaceEntity.self, identifier: place.id)
            }
            if donate {
                let intent = OpenCityPlaceIntent()
                intent.target = place
                IntentDonationManager.shared.donate(intent: intent)
            }
        } else if let camera = location as? Camera, let panorama = CityPanoramaEntity(camera) {
            if #available(iOS 18.4, *) {
                detail.view.appEntityIdentifier = EntityIdentifier(for: CityPanoramaEntity.self, identifier: panorama.id)
            }
            if donate {
                let intent = OpenCityPanoramaIntent()
                intent.target = panorama
                IntentDonationManager.shared.donate(intent: intent)
            }
        } else if #available(iOS 18.4, *), let station = location as? MapFeature.PetrolStationViewModel {
            detail.view.appEntityIdentifier = EntityIdentifier(for: FuelStationEntity.self, identifier: station.id)
        }
    }
}
