import AppIntents
import Events
import EFAAPI
import UIKit

nonisolated enum CityDestination: Sendable {
    case section(CitySection)
    case place(String)
    case panorama(Int)
    case searchMap(String)
    case departures(TransitLocation)
    case connections(TransitLocation, TransitLocation)
    case station(String)
    case news(URL)
    case broadcast(URL)
    case event(Event)
    case searchEvents(String)
    case parking(ParkingAreaEntity)
}

extension AppIntent {
    /// Use the scene chosen by iOS. Older systems foreground the app before perform().
    @MainActor
    func navigate(to destination: CityDestination) async throws {
        if #available(iOS 26, *),
           let scene = (self as? any UISceneAppIntent)?.uiScene,
           let delegate = scene.delegate as? SceneDelegate {
            return try await delegate.applicationCoordinator.open(destination)
        }

        let scenes = UIApplication.shared.connectedScenes.compactMap { $0.delegate as? SceneDelegate }
        guard let delegate = scenes.first(where: { $0.window?.isKeyWindow == true })
                ?? scenes.first(where: { $0.window?.windowScene?.activationState == .foregroundActive })
                ?? scenes.first else { throw CityIntentError.noWindow }
        try await delegate.applicationCoordinator.open(destination)
    }
}
