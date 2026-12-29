//
//  MapContainerViewController.swift
//  Moers
//
//  Created by Lennart Fischer on 15.04.18.
//  Copyright © 2018 Lennart Fischer. All rights reserved.
//

import Core
import UIKit
import SwiftUI
import CoreLocation
import FactoryKit
import FuelFeature

public class MapContainerViewController: UISplitViewController {

    @LazyInjected(\.entryManager) var entryManager
    @LazyInjected(\.petrolService) var petrolManager
    @LazyInjected(\.cameraManager) var cameraManager
    
    public weak var coordinator: MapCoordintor?
    
    public let mapViewController: MapViewController
    public let searchViewController: SearchDrawerViewController
    public var locations: [Location] = []
    private(set) weak var selectedLocation: Location?
    let panelNavigationController: UINavigationController
    let searchSheet = MapSheetHostController()
    let clusterSheet = MapSheetHostController()
    let detailSheet = MapSheetHostController()
    private var sheets: [MapSheetHostController] { [searchSheet, clusterSheet, detailSheet] }
    private var clusterCoordinate: CLLocationCoordinate2D?
    private(set) var showsRegularMap = false
    private var usesWideLayout: Bool {
        if #available(iOS 27, *), traitCollection.verticalSizeClass == .compact {
            return view.bounds.width >= 640
        }
        return traitCollection.horizontalSizeClass == .regular
    }
    private var usesSidebar: Bool {
        if #available(iOS 27, *) { return false }
        return showsRegularMap
    }
    private let mapNavigationController: UINavigationController
    private var wantsPanelVisible = false
    private var isTransitioning = false
    private var pendingSearchFocus = false
    private var suspensionCompletions: [() -> Void] = []

    public init(
        mapViewController: MapViewController = MapViewController(),
        searchViewController: SearchDrawerViewController = SearchDrawerViewController(),
        panelNavigationController: UINavigationController? = nil
    ) {
        self.mapViewController = mapViewController
        self.searchViewController = searchViewController
        self.panelNavigationController = panelNavigationController ?? UINavigationController(
            navigationBarClass: MapSearchNavigationBar.self, toolbarClass: nil
        )
        mapNavigationController = UINavigationController(rootViewController: mapViewController)
        super.init(style: .doubleColumn)
        if #available(iOS 27, *) {
            preferredDisplayMode = .secondaryOnly
        } else {
            preferredDisplayMode = .oneBesideSecondary
        }
        preferredSplitBehavior = .tile
        minimumPrimaryColumnWidth = 280
        maximumPrimaryColumnWidth = 400
        preferredPrimaryColumnWidthFraction = 0.32
        displayModeButtonVisibility = .never
        delegate = self
        mapNavigationController.setNavigationBarHidden(true, animated: false)
        setViewController(mapNavigationController, for: .secondary)
        mapViewController.container = self
        searchViewController.container = self
        self.panelNavigationController.setViewControllers([searchViewController], animated: false)
        self.panelNavigationController.isModalInPresentation = true
        searchSheet.panel = self.panelNavigationController
        for host in sheets { host.transition.sheetDelegate = self }
        clusterSheet.transition.compactHeight = 120
        detailSheet.transition.compactHeight = 104
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        for host in sheets { host.install(in: mapViewController) }
        registerForTraitChanges([UITraitHorizontalSizeClass.self, UITraitVerticalSizeClass.self]) { (controller: MapContainerViewController, _) in
            controller.updatePanelPresentation()
        }
        loadData()
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        resumePanelPresentation()
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        resumePanelPresentation()
    }

    public override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if let tabBarController, tabBarController.selectedViewController !== self {
            suspendPanelPresentation()
        }
    }

    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let underTabs = hasBottomPhoneTabs
        for host in sheets { host.updateBottomEdge(underTabs: underTabs) }
        updatePanelPresentation()
    }

    private func updateSheetInsets() {
        // The presentation area already excludes the side tabs. UIKit also insets each page.
        var insets = UIEdgeInsets.zero
        if #available(iOS 27.1, *), traitCollection.verticalBarEdge != .unspecified {
            insets.left = -view.safeAreaInsets.left
            insets.right = -view.safeAreaInsets.right
        }
        for page in sheets.compactMap({ $0.panel?.viewControllers.first }) where page.additionalSafeAreaInsets != insets {
            page.additionalSafeAreaInsets = insets
        }
    }

    private var hasBottomPhoneTabs: Bool {
        guard traitCollection.userInterfaceIdiom == .phone, let window = view.window else { return false }
        if #available(iOS 27.1, *), traitCollection.verticalBarEdge != .unspecified { return false }
        return view.safeAreaInsets.bottom > window.safeAreaInsets.bottom
    }

    public override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: nil) { [weak self] _ in
            self?.centerSelection(animated: false)
        }
    }

    public func showSearch(focusSearch: Bool = false, animated: Bool = true) {
        pendingSearchFocus = focusSearch
        if !focusSearch { searchViewController.searchController.searchBar.resignFirstResponder() }
        clearMapSelection()
        detailSheet.panel = nil
        clusterSheet.panel = nil
        clusterCoordinate = nil
        let detent = focusSearch ? UISheetPresentationController.Detent.Identifier.large : MapSheetPresentationController.compactDetent
        searchSheet.transition.selectedDetentIdentifier = detent
        searchSheet.setDetent(detent, animated: animated)
        wantsPanelVisible = true
        updatePanelPresentation(animated: animated)
    }

    func showLocation(_ location: Location, fromCluster: Bool = false, animated: Bool = true) {
        guard selectedLocation !== location || detailSheet.panel == nil else { return }
        if !fromCluster {
            clusterSheet.panel = nil
            clusterCoordinate = nil
        }
        let detail = DetailViewController()
        detail.coordinator = coordinator
        detail.selectedLocation = location
        if let selectedLocation { mapViewController.restoreClustering(for: selectedLocation) }
        selectedLocation = location
        mapViewController.selectLocation(location, animated: animated)
        showOverlay(detail, in: detailSheet, animated: animated)
    }

    func showCluster(_ locations: [Location], at coordinate: CLLocationCoordinate2D? = nil, animated: Bool = true) {
        clearMapSelection()
        detailSheet.panel = nil
        clusterCoordinate = coordinate
        let selection = SelectionViewController()
        selection.container = self
        selection.clusteredLocations = locations
        showOverlay(selection, in: clusterSheet, animated: animated)
    }

    private func showOverlay(_ content: UIViewController, in host: MapSheetHostController, animated: Bool) {
        pendingSearchFocus = false
        panelNavigationController.viewIfLoaded?.endEditing(true)
        content.navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .close, target: self, action: #selector(closeOverlay)
        )
        content.navigationItem.rightBarButtonItem?.accessibilityIdentifier = "MapSheetCloseButton"
        // Keep the search and cluster controllers in place, including their scroll positions.
        // Each overlay has its own bar for Close and for actions such as editing an entry.
        host.panel = UINavigationController(rootViewController: content)
        let actionsOnly = host === detailSheet && selectedLocation is Camera
        host.transition.showsActionsOnly = actionsOnly
        host.transition.selectedDetentIdentifier = actionsOnly ? MapSheetPresentationController.actionsDetent : .medium
        if let detent = searchSheet.sheet?.selectedDetentIdentifier { searchSheet.transition.selectedDetentIdentifier = detent }
        wantsPanelVisible = true
        updatePanelPresentation(animated: animated)
    }

    @objc func closeOverlay() {
        let host = detailSheet.panel == nil ? clusterSheet : detailSheet
        removeOverlay(host)
        updatePanelPresentation(animated: true)
    }

    private func removeOverlay(_ host: MapSheetHostController) {
        host.panel = nil
        if host === clusterSheet { clusterCoordinate = nil }
        clearMapSelection()
    }

    public func resumePanelPresentation() {
        wantsPanelVisible = true
        updatePanelPresentation()
    }

    public func suspendPanelPresentation(completion: (() -> Void)? = nil) {
        wantsPanelVisible = false
        pendingSearchFocus = false
        panelNavigationController.viewIfLoaded?.endEditing(true)
        if let completion { suspensionCompletions.append(completion) }
        updatePanelPresentation()
    }

    func updatePanelPresentation(animated: Bool = false) {
        guard isViewLoaded else {
            finishSuspension()
            return
        }
        guard !isTransitioning else { return }
        let isSelectedTab = tabBarController.map { $0.selectedViewController === self } ?? true
        let visible = wantsPanelVisible && isSelectedTab && suspensionCompletions.isEmpty
        let regular = usesWideLayout
        let leaving = !visible || regular != showsRegularMap
        searchSheet.isCovered = detailSheet.panel != nil || clusterSheet.panel != nil
        clusterSheet.isCovered = detailSheet.panel != nil
        updateSheetInsets()
        updateCompactSheetHeight()

        // UIKit must finish removing the top sheet before a tab or width change can move its presenter.
        if let host = sheets.reversed().first(where: {
            $0.presentedViewController != nil && (leaving || $0.presentedViewController !== $0.panel)
        }) {
            isTransitioning = true
            host.dismiss(animated: animated && !leaving && host.panel == nil) { [weak self] in
                self?.isTransitioning = false
                self?.updatePanelPresentation(animated: animated)
            }
            return
        }

        guard visible else {
            finishSuspension()
            return
        }
        if regular != showsRegularMap { updateSearchPlacement(regular: regular) }
        if let host = sheets.first(where: {
            $0.panel != nil && $0.presentedViewController == nil && ($0 !== searchSheet || !usesSidebar)
        }) {
            presentSheet(in: host, animated: animated)
        } else {
            focusSearchIfNeeded()
        }
    }

    private func presentSheet(in host: MapSheetHostController, animated: Bool) {
        guard let panel = host.panel, host.viewIfLoaded?.window != nil else { return }
        isTransitioning = true
        host.presentPanel(panel, animated: animated && host !== searchSheet) { [weak self] in
            guard let self else { return }
            isTransitioning = false
            if host !== searchSheet { centerSelection(animated: animated) }
            updatePanelPresentation(animated: animated)
        }
    }

    private func centerSelection(animated: Bool) {
        let host = selectedLocation == nil ? clusterSheet : detailSheet
        guard let coordinate = selectedLocation?.coordinate ?? clusterCoordinate,
              let panel = host.panel?.viewIfLoaded, panel.window != nil else { return }
        mapViewController.center(coordinate, above: panel, animated: animated)
    }

    func updateCompactSheetHeight() {
        // Below 104 pt UIKit floats the sheet behind the tabs. Keep the sheet attached and
        // take the excess out of the bottom inset while the top sheet shows just its title row.
        var minimum: CGFloat = 0
        if #available(iOS 26, *), hasBottomPhoneTabs, !usesWideLayout { minimum = 104 }
        let measured = searchViewController.compactSheetHeight
        let height = max(minimum, measured)
        let active = sheets.last { $0.panel != nil }
        let detent = active?.sheet?.selectedDetentIdentifier ?? active?.transition.selectedDetentIdentifier
        let row = active === searchSheet ? measured : active?.compactTitleHeight ?? minimum
        let inset = detent == MapSheetPresentationController.compactDetent ? min(0, row - minimum) : 0
        if abs(additionalSafeAreaInsets.bottom - inset) > 0.5 { additionalSafeAreaInsets.bottom = inset }
        guard abs(searchSheet.transition.compactHeight - height) > 0.5 else { return }
        searchSheet.transition.compactHeight = height
        searchSheet.sheet?.invalidateDetents()
    }

    private func finishSuspension() {
        let completions = suspensionCompletions
        suspensionCompletions.removeAll()
        completions.forEach { $0() }
    }

    private func updateSearchPlacement(regular: Bool) {
        if usesSidebar { setViewController(nil, for: .primary) }
        showsRegularMap = regular
        for host in sheets { host.transition.prefersLeadingEdge = regular }
        if usesSidebar {
            setViewController(panelNavigationController, for: .primary)
        } else if regular, traitCollection.verticalSizeClass != .compact,
                  searchSheet.transition.selectedDetentIdentifier == MapSheetPresentationController.compactDetent {
            searchSheet.transition.selectedDetentIdentifier = .medium
        }
    }

    private func focusSearchIfNeeded() {
        guard pendingSearchFocus, !isTransitioning,
              panelNavigationController.viewIfLoaded?.window != nil else { return }
        pendingSearchFocus = false
        searchViewController.focusSearch()
    }

    private func clearMapSelection() {
        if let selectedLocation { mapViewController.restoreClustering(for: selectedLocation) }
        selectedLocation = nil
        for annotation in mapViewController.map.selectedAnnotations {
            mapViewController.map.deselectAnnotation(annotation, animated: false)
        }
    }

    // MARK: - Private Methods

    public func loadData() {
        
        self.locations.removeAll()
        
        Task {
            
            await self.loadEntries()
            self.loadPetrolStations()
            await self.loadCameras()
            
        }
        
    }
    
    // MARK: - Public Methods
    
    public func addLocation(_ location: Location) {
        
        self.locations.append(location)
        
        self.mapViewController.addLocation(location)
        self.searchViewController.addLocation(location)
        
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}

private extension MapContainerViewController {
    func loadEntries() async {
        
        do {
            
            let entries = try await entryManager.get()
            
            self.searchViewController.didReceiveEntries(entries)
            self.mapViewController.didReceiveEntries(entries)
            
            self.locations = self.locations.filter { !($0 is Entry) }
            self.locations.append(contentsOf: entries)
            
        } catch {
            print(error.localizedDescription)
        }
        
    }
    
    func loadCameras() async {

        do {
            let cameras = try await cameraManager.getCameras(shouldReload: false)

            self.searchViewController.didReceiveCameras(cameras)
            self.mapViewController.didReceiveCameras(cameras)

            self.locations = self.locations.filter { !($0 is Camera) }
            self.locations.append(contentsOf: cameras)
        } catch {
            print(error.localizedDescription)
        }

    }
    
    func loadPetrolStations() {
        
        Task {
            do {
                let preferredPetrolType = petrolManager.petrolType
                
                let petrolStations = try await petrolManager.getPetrolStations(
                    coordinate: CLLocationCoordinate2D(latitude: 51.4516, longitude: 6.6255),
                    radius: 10,
                    sorting: .distance,
                    type: preferredPetrolType,
                    shouldReload: false
                )
                
                await MainActor.run {
                    
                    let stations = petrolStations.map { (petrolStation: FuelFeature.PetrolStation) in
                        
                        return MapFeature.PetrolStationViewModel(
                            id: petrolStation.id,
                            name: petrolStation.name,
                            brand: petrolStation.name,
                            street: petrolStation.street,
                            place: petrolStation.place,
                            houseNumber: petrolStation.houseNumber,
                            postCode: petrolStation.postCode,
                            lat: petrolStation.lat, lng: petrolStation.lng,
                            // The fuel service measures from the city center. LocationManager supplies the user's distance.
                            dist: nil,
                            diesel: petrolStation.diesel,
                            e5: petrolStation.e5,
                            e10: petrolStation.e10,
                            price: petrolStation.price,
                            isOpen: petrolStation.isOpen,
                            wholeDay: petrolStation.wholeDay,
                            openingTimes: (petrolStation.openingTimes ?? []).map { openingTime in
                                MapFeature.PetrolStationViewModel.TimeEntry(
                                    text: openingTime.text, start: openingTime.start, end: openingTime.end
                                )
                            },
                            overrides: petrolStation.overrides,
                            state: petrolStation.state
                        )
                        
                    }
                    
                    self.searchViewController.didReceivePetrolStations(stations)
                    self.mapViewController.didReceivePetrolStations(stations)
                    
                    self.locations = self.locations.filter { !($0 is MapFeature.PetrolStationViewModel) }
                    self.locations.append(contentsOf: stations)
                    
                }
            } catch {
                print("Error loading petrol stations: \(error.localizedDescription)")
            }
        }
        
    }
    
}

extension MapContainerViewController: UISplitViewControllerDelegate {
    public func splitViewController(
        _ splitViewController: UISplitViewController,
        topColumnForCollapsingToProposedTopColumn proposedTopColumn: UISplitViewController.Column
    ) -> UISplitViewController.Column {
        .secondary
    }
}

extension MapContainerViewController: UISheetPresentationControllerDelegate {
    public func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        guard let host = sheets.first(where: { $0.panel === presentationController.presentedViewController }),
              host !== searchSheet else { return }
        removeOverlay(host)
        updatePanelPresentation()
    }

    public func sheetPresentationControllerDidChangeSelectedDetentIdentifier(_ sheet: UISheetPresentationController) {
        guard let host = sheets.first(where: { $0.panel === sheet.presentedViewController }) else { return }
        host.transition.selectedDetentIdentifier = sheet.selectedDetentIdentifier ?? .medium
        updateCompactSheetHeight()
        if host === searchSheet, sheet.selectedDetentIdentifier == MapSheetPresentationController.compactDetent {
            searchViewController.searchController.searchBar.resignFirstResponder()
        }
    }
}

#Preview {
    MapContainerViewController()
}
