import AppIntents
import EFAUI
import FactoryKit
import FuelFeature
import MapFeature
import ParkingFeature
import SafariServices
import SwiftUI
import UIKit

extension ApplicationCoordinator {
    // One exhaustive dispatch for each kind of content the system can open.
    // swiftlint:disable:next cyclomatic_complexity
    func open(_ destination: CityDestination) async throws {
        try await prepareForIntent()
        switch destination {
        case .section(let section):
            openSection(section)
        case .place(let id):
            openMap()
            guard await currentMap.mainViewController.showEntry(id: id) else { throw CityIntentError.missingItem }
        case .panorama(let id):
            openMap()
            guard await currentMap.mainViewController.showPanorama(id: id) else { throw CityIntentError.missingItem }
        case .searchMap(let term):
            searchMap(for: term)
        case .departures(let stop):
            openTransportationOverview()
            guard let planner = currentOther.navigationController.topViewController as? TripConfigurationViewController else {
                throw CityIntentError.noWindow
            }
            planner.showDepartures(at: stop)
        case .connections(let origin, let destination):
            openTransportationSearch(data: TripSearchActivityData(
                origin: origin.name, destination: destination.name,
                originID: origin.routingIdentifier, destinationID: destination.routingIdentifier
            ))
        case .station(let id):
            let screen = FuelStationDetailScreen {
                try await Container.shared.petrolService().getPetrolStation(id: id)
            }
            showDashboardDetail(screen, entity: EntityIdentifier(for: FuelStationEntity.self, identifier: id))
        case .broadcast(let url):
            openOther()
            currentOther.showBuergerfunk(animated: false)
            currentOther.navigationController.present(SFSafariViewController(url: url), animated: true)
        case .news(let url):
            openNewsArticle(url: url)
        case .event(let event):
            openEventsOverview()
            currentEvents.eventViewController.showEventDetailViewController(for: event)
        case .searchEvents(let text):
            openEventsOverview()
            currentEvents.eventViewController.showSearchResults(for: text)
        case .parking(let carPark):
            let area = carPark.area
            let model = ParkingAreaViewModel(
                title: area.name, free: carPark.freeSpaces ?? 0, total: area.capacity ?? 0, location: area.location,
                currentOpeningState: area.currentOpeningState, updatedAt: area.updatedAt ?? .distantPast
            )
            let screen = ParkingAreaDetailScreen(viewModel: model, showsOccupancy: carPark.freeSpaces != nil)
            showDashboardDetail(screen, entity: EntityIdentifier(for: carPark))
        }
    }

    private func prepareForIntent() async throws {
        try Task.checkCancellation()
        let root = rootViewController()
        if let tabs = root as? AppTabBarController, tabs.selectedViewController === currentMap.rootViewController {
            await withCheckedContinuation { continuation in
                currentMap.mainViewController.suspendPanelPresentation { continuation.resume() }
            }
        }
        // An article can be replaced. Leave onboarding, alerts and forms to the user.
        if let modal = root.presentedViewController {
            guard modal is SFSafariViewController || modal is UISearchController else {
                throw CityIntentError.finishCurrentAction
            }
            await withCheckedContinuation { continuation in
                modal.dismiss(animated: false) { continuation.resume() }
            }
        }
        try Task.checkCancellation()
    }

    private func searchMap(for term: String) {
        openMap()
        let map = currentMap.mainViewController
        map.loadViewIfNeeded()
        let drawer = map.searchViewController
        drawer.loadViewIfNeeded()
        drawer.searchController.searchBar.searchTextField.tokens = []
        drawer.searchController.searchBar.text = term
        drawer.updateSearchResults(for: drawer.searchController)
        map.showSearch(focusSearch: true, animated: false)
    }

    private func showDashboardDetail(_ view: some View, entity: EntityIdentifier? = nil) {
        openDashboard()
        let controller = UIHostingController(rootView: view)
        if #available(iOS 18.4, *), let entity { controller.view.appEntityIdentifier = entity }
        currentDashboard.navigationController.pushViewController(controller, animated: false)
    }

    // swiftlint:disable:next cyclomatic_complexity
    private func openSection(_ section: CitySection) {
        switch section {
        case .dashboard: openDashboard()
        case .waste: openRubbishScheduleDetails()
        case .parking: showDashboardDetail(ParkingAreaList(parkingService: Container.shared.parkingService()))
        case .parkingTimer: showDashboardDetail(ParkingTimerScreen())
        case .fuel: openFuelStationList()
        case .news: openNewsOverview()
        case .map: openMap()
        case .events: openEventsOverview()
        case .transport: openTransportationOverview()
        case .radio: openBuergerfunk()
        case .addPlace:
            openOther()
            currentOther.showAddEntry()
        case .settings: openSettings()
        case .shortcuts:
            openOther()
            currentOther.showSiriShortcuts()
        case .about:
            openOther()
            currentOther.showAbout()
        }
    }
}
