//
//  FestivalMapViewController.swift
//  moers festival
//
//  Created by Lennart Fischer on 20.03.26.
//  Copyright © 2026 Code for Niederrhein. All rights reserved.
//

import UIKit
import MapKit
import Core
import Events
import FactoryKit
import Combine
import OSLog

public class FestivalMapViewController: UIViewController {
    
    // MARK: - Properties
    
    @LazyInjected(\.placeRepository) var placeRepository
    @LazyInjected(\.locationEventService) var locationService
    
    public var coordinator: EventCoordinator?
    
    private var cancellables = Set<AnyCancellable>()
    private var loadTask: Task<Void, Never>?
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "moers-festival", category: "FestivalMapViewController")
    
    private lazy var mapView: FestivalMapView = {
        let map = FestivalMapView()
        map.translatesAutoresizingMaskIntoConstraints = false
        map.delegate = self
        map.mapType = .mutedStandard
        map.showsUserLocation = true
        map.showsCompass = false
        map.accessibilityIdentifier = "FestivalMap"
        return map
    }()
    
    private var drawerViewController: NewMapDrawerViewController?
    private var drawerNavigationController: MapSheetNavigationController?
    private var mapConstraints: [NSLayoutConstraint] = []
    private var placesByID: [Place.ID: Place] = [:]
    private var overlayPanelController: MapPanelContainerController?
    private var sheetTransitioningDelegate: TabSheetTransitioningDelegate?
    private var detailTransitioningDelegate: TabSheetTransitioningDelegate?
    private var venueDetailNavigationController: MapSheetNavigationController?
    private var pendingVenueID: Place.ID?
    private var drawerDetent: UISheetPresentationController.Detent.Identifier = .mapSearch
    private var drawerTransitionIsInProgress = false
    private var wantsDrawerVisible = false
    private var wasHiddenByTabSelection = false
    private var suspensionCompletions: [() -> Void] = []
    private var currentFeatures: [StylableFeature] = []
    private var festivalGeoData: FGDCollection?
    
    /// Hosts the sheets between the horizontal safe-area edges, so they stay beside a vertical tab bar.
    private let sheetHost = MapSheetHostController()
    private var sheetAreaBottom: NSLayoutConstraint?
    /// A place opens as its own sheet over the search sheet, in the same area.
    private let detailSheetHost = MapSheetHostController()

    /// Like Apple Maps, a wide map docks its sheets at the leading edge.
    private var usesDockedSheet: Bool {
        traitCollection.horizontalSizeClass == .regular && TabSheetPresentationController.supportsDocking
    }

    /// Systems without sheet docking show the search in a split view sidebar.
    private var usesOverlayPanels: Bool {
        traitCollection.horizontalSizeClass == .regular && !TabSheetPresentationController.supportsDocking
    }
    
    // MARK: - Lifecycle
    
    public override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupConstraints()
        setupMap()
        setupListeners()
        registerForTraitChanges([UITraitHorizontalSizeClass.self]) { (self: FestivalMapViewController, _) in
            self.configureVenueNavigation()
            self.updateDrawerPresentation()
        }
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (self: FestivalMapViewController, _) in
            self.setNeedsStatusBarAppearanceUpdate()
        }

        loadTask = Task { [weak self] in
            guard let self else { return }
            await loadFestivalDataFromDisk()
            await locationService.updateLocalFestivalArchive(force: false)
            await loadFestivalDataFromDisk()
        }
    }
    
    public override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)

        if wasHiddenByTabSelection || !drawerTransitionIsInProgress {
            wasHiddenByTabSelection = false
            resumeDrawerPresentation()
        }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(receiveUpdateGeoData),
            name: .updateFestivalGeoData,
            object: nil
        )
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        updateDrawerPresentation()
    }

    public override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)

        if let tabBarController, tabBarController.selectedViewController !== self {
            wasHiddenByTabSelection = true
            suspendDrawerPresentation()
        }
        NotificationCenter.default.removeObserver(self, name: .updateFestivalGeoData, object: nil)
    }

    deinit {
        loadTask?.cancel()
    }
    
    public override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        // A tab bar along the bottom edge keeps the sheets above it; beside or above the map it takes nothing from them.
        let hasBottomTabBar = view.safeAreaInsets.bottom > (view.window?.safeAreaInsets.bottom ?? 0)
        sheetAreaBottom?.constant = hasBottomTabBar ? -view.safeAreaInsets.bottom : 0
    }

    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateDrawerPresentation()
    }

    @objc private func receiveUpdateGeoData() {
        Task { [weak self] in await self?.loadFestivalDataFromDisk() }
    }
    
    // MARK: - Setup
    
    private func setupUI() {
        
        view.backgroundColor = .systemBackground
        
        view.addSubview(mapView)

        // UIKit lays a presentation out in the bounds of the view that contains its context.
        let sheetArea = PassthroughView()
        sheetArea.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(sheetArea)
        for host in [sheetHost, detailSheetHost] {
            addChild(host)
            host.view.frame = sheetArea.bounds
            host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            sheetArea.addSubview(host.view)
            host.didMove(toParent: self)
        }
        NSLayoutConstraint.activate([
            sheetArea.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            sheetArea.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            sheetArea.topAnchor.constraint(equalTo: view.topAnchor)
        ])
        sheetAreaBottom = sheetArea.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        sheetAreaBottom?.isActive = true
        
    }
    
    private func setupConstraints() {
        attachMap(to: view)
    }

    private func attachMap(to container: UIView) {
        NSLayoutConstraint.deactivate(mapConstraints)
        mapView.removeFromSuperview()
        // The map stays below the area that hosts its sheets.
        container.insertSubview(mapView, at: 0)
        mapConstraints = [
            mapView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            mapView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            mapView.topAnchor.constraint(equalTo: container.topAnchor),
            mapView.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ]
        NSLayoutConstraint.activate(mapConstraints)

    }

    private func setupMap() {
        
        let center = CLLocationCoordinate2D(
            latitude: 51.45020,
            longitude: 6.62546
        )
        
        let region = MKCoordinateRegion(
            center: center,
            span: MKCoordinateSpan(latitudeDelta: 0.0068973157154204046, longitudeDelta: 0.009139409120026976)
        )
        
        mapView.setRegion(region, animated: false)
        
        mapView.setCamera(
            MKMapCamera(
                lookingAtCenter: center,
                fromDistance: 1211,
                pitch: 0,
                heading: 341
            ),
            animated: false
        )
        
        mapView.pointOfInterestFilter = MKPointOfInterestFilter(including: [.publicTransport])
        
    }
    
    private func setupListeners() {
        
        placeRepository.changeObserver()
            .receive(on: DispatchQueue.main)
            .sink { _ in
                
            } receiveValue: { [weak self] places in
                guard let self = self else { return }
                
                self.placesByID = Dictionary(places.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
                let existingVenueAnnotations = self.mapView.annotations.filter { $0 is VenueAnnotation }
                self.mapView.removeAnnotations(existingVenueAnnotations)
                
                let venueAnnotations = places.map { place in
                    VenueAnnotation(
                        title: place.name,
                        coordinate: CLLocationCoordinate2D(latitude: place.lat, longitude: place.lng),
                        placeID: place.id
                    )
                }
                
                self.mapView.addAnnotations(venueAnnotations)
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Data Loading

    @MainActor
    private func loadFestivalDataFromDisk() async {
        guard let directory = LocalFGDStore.directory() else { return }
        do {
            let collection = try FGDArchiveDecoder().decode(directory)
            applyFestivalData(collection)
        } catch {
            logger.error("Failed to decode festival geo data: \(error)")
        }
    }

    @MainActor
    private func applyFestivalData(_ collection: FGDCollection) {
        festivalGeoData = collection
        currentFeatures = []
        currentFeatures.append(contentsOf: collection.surfaces)
        currentFeatures.append(contentsOf: collection.stages)
        currentFeatures.append(contentsOf: collection.camping)
        currentFeatures.append(contentsOf: collection.transporation)
        currentFeatures.append(contentsOf: collection.dorf)
        currentFeatures.append(contentsOf: collection.medicalService)
        currentFeatures.append(contentsOf: collection.toilets)
        currentFeatures.append(contentsOf: collection.tickets)
        addOverlays()
        showAnnotationsIfNeeded()
        drawerViewController?.updateBooths(collection.dorf)
    }
    
    private func addOverlays() {
        
        mapView.removeOverlays(mapView.overlays)
        
        let currentGeometry = currentFeatures.flatMap { $0.geometry }
        let currentOverlays = currentGeometry.compactMap { $0 as? MKOverlay }
        
        mapView.addOverlays(currentOverlays)
    }
    
    private func showAnnotationsIfNeeded() {
        
        addAnnotationsIfNeeded(festivalGeoData?.dorf, threshold: DorfAnnotation.mapScaleThreshold)
        addAnnotationsIfNeeded(festivalGeoData?.toilets, threshold: ToiletAnnotation.mapScaleThreshold)
        addAnnotationsIfNeeded(festivalGeoData?.medicalService, threshold: MedicalServiceAnnotation.mapScaleThreshold)
        addAnnotationsIfNeeded(festivalGeoData?.transporation, threshold: BikeAnnotation.mapScaleThreshold)
        addAnnotationsIfNeeded(festivalGeoData?.tickets, threshold: TicketAnnotation.mapScaleThreshold)
    }
    
    private func addAnnotationsIfNeeded(_ features: [DorfFeature]?, threshold: Double) {
        
        let scale = mapView.region.span.latitudeDelta
        
        if scale <= threshold {
            
            if let features = features {
                let annotations = features.map { $0.toAnnotation() }
                mapView.addAnnotations(annotations)
            }
            
        }
    }
    
    private func addAnnotationsIfNeeded(_ features: [ToiletFeature]?, threshold: Double) {
        
        let scale = mapView.region.span.latitudeDelta
        
        if scale <= threshold {
            
            if let features = features {
                let annotations = features.map { $0.toAnnotation() }
                mapView.addAnnotations(annotations)
            }
            
        }
    }
    
    private func addAnnotationsIfNeeded(_ features: [MedicalServiceFeature]?, threshold: Double) {
        
        let scale = mapView.region.span.latitudeDelta
        
        if scale <= threshold {
            
            if let features = features {
                let annotations = features.map { $0.toAnnotation() }
                mapView.addAnnotations(annotations)
            }
            
        }
    }
    
    private func addAnnotationsIfNeeded(_ features: [TransportationFeature]?, threshold: Double) {
        
        let scale = mapView.region.span.latitudeDelta
        
        if scale <= threshold {
            
            if let features = features {
                let annotations = features.map { $0.toAnnotation() }
                mapView.addAnnotations(annotations)
            }
            
        }
    }
    
    private func addAnnotationsIfNeeded(_ features: [TicketFeature]?, threshold: Double) {
        
        let scale = mapView.region.span.latitudeDelta
        
        if scale <= threshold {
            
            if let features = features {
                let annotations = features.map { $0.toAnnotation() }
                mapView.addAnnotations(annotations)
            }
            
        }
    }
    
    func focusOnFeature(_ feature: DorfFeature) {
        
        let camera = MKMapCamera(
            lookingAtCenter: feature.toAnnotation().coordinate,
            fromDistance: 50,
            pitch: 0,
            heading: 0
        )
        
        mapView.setCamera(camera, animated: true)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self = self else { return }
            
            if let annotation = self.mapView.annotations.first(where: {
                guard let featureAnnotation = $0 as? DorfAnnotation else { return false }
                return featureAnnotation.coordinate == feature.toAnnotation().coordinate
            }) {
                self.mapView.selectAnnotation(annotation, animated: true)
            }
        }
    }
    
    public override var preferredStatusBarStyle: UIStatusBarStyle {
        if traitCollection.userInterfaceStyle == .dark {
            return .lightContent
        } else {
            return .darkContent
        }
    }
    
}

extension FestivalMapViewController {

    private func ensureDrawer() -> NewMapDrawerViewController {
        if let drawerViewController { return drawerViewController }
        let drawer = NewMapDrawerViewController()
        drawer.delegate = self
        drawer.onDidAppear = { [weak self] in self?.updateDrawerPresentation() }
        if let dorf = festivalGeoData?.dorf {
            drawer.updateBooths(dorf)
        }
        drawer.mapToolbarItems = makeMapToolbarItems()
        drawer.onHeaderHeightChange = { [weak self] in
            (self?.drawerNavigationController?.presentationController as? UISheetPresentationController)?.invalidateDetents()
        }
        drawerNavigationController = MapSheetNavigationController(rootViewController: drawer)
        drawerViewController = drawer
        return drawer
    }

    private func makeMapToolbarItems() -> [UIBarButtonItem] {
        let location = UIBarButtonItem(title: String(localized: "My location"), image: UIImage(systemName: "location"), primaryAction: UIAction { [weak self] _ in
            self?.mapView.setUserTrackingMode(.follow, animated: true)
        })
        let standard = UIAction(title: String(localized: "Map"), image: UIImage(systemName: "map")) { [weak self] _ in
            self?.mapView.mapType = .mutedStandard
        }
        let satellite = UIAction(title: String(localized: "Satellite"), image: UIImage(systemName: "globe.americas")) { [weak self] _ in
            self?.mapView.mapType = .hybrid
        }
        let style = UIBarButtonItem(title: String(localized: "Map style"), image: UIImage(systemName: "map"), menu: UIMenu(children: [standard, satellite]))
        if #available(iOS 27.1, *) {
            location.axisBehavior = .horizontalOnly
            style.axisBehavior = .horizontalOnly
        }
        return [location, .flexibleSpace(), style]
    }

    private func installOverlayPanels(with drawer: NewMapDrawerViewController) {
        guard let navigation = drawerNavigationController else { return }
        drawer.configureMapControls(usesSidebar: true)
        let overlay = MapPanelContainerController()
        overlay.onDetailClose = { [weak self] in
            self?.venueDetailNavigationController = nil
            self?.clearVenueSelection()
        }
        overlayPanelController = overlay
        addChild(overlay)
        overlay.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(overlay.view)
        NSLayoutConstraint.activate([
            overlay.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            overlay.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            overlay.view.topAnchor.constraint(equalTo: view.topAnchor),
            overlay.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        overlay.installBasePanel(with: navigation)
        attachMap(to: overlay.mapContentView)
        overlay.didMove(toParent: self)
        if let detail = venueDetailNavigationController {
            configureVenueNavigation()
            overlay.showDetailPanel(with: detail, animated: false)
        }
    }

    private func removeOverlayPanels() {
        guard let overlay = overlayPanelController else { return }
        attachMap(to: view)
        overlay.releasePanels()
        overlay.willMove(toParent: nil)
        overlay.view.removeFromSuperview()
        overlay.removeFromParent()
        overlayPanelController = nil
    }

    // MARK: - Sheet Presentation

    func resumeDrawerPresentation() {
        guard suspensionCompletions.isEmpty else { return }
        wantsDrawerVisible = true
        updateDrawerPresentation()
    }

    func suspendDrawerPresentation(completion: (() -> Void)? = nil) {
        wantsDrawerVisible = false
        saveDrawerDetent()
        if let completion { suspensionCompletions.append(completion) }
        guard !drawerTransitionIsInProgress else { return }
        if let detail = venueDetailNavigationController, detail.presentingViewController != nil {
            drawerTransitionIsInProgress = true
            detail.dismiss(animated: false) { [weak self] in self?.finishDrawerTransition() }
            return
        }
        guard let drawer = drawerNavigationController, drawer.presentingViewController != nil else {
            let completions = suspensionCompletions
            suspensionCompletions.removeAll()
            completions.forEach { $0() }
            return
        }
        drawerTransitionIsInProgress = true
        drawer.dismiss(animated: false) { [weak self] in
            guard let self else { return }
            self.finishDrawerTransition()
        }
    }

    private func finishDrawerTransition() {
        drawerTransitionIsInProgress = false
        if let pendingVenueID {
            self.pendingVenueID = nil
            showPlaceDetail(placeID: pendingVenueID)
        }
        if !wantsDrawerVisible { suspendDrawerPresentation() }
        updateDrawerPresentation()
    }

    private func saveDrawerDetent() {
        if let sheet = drawerNavigationController?.presentationController as? UISheetPresentationController,
           let detent = sheet.selectedDetentIdentifier {
            drawerDetent = detent
        }
    }

    private func updateDrawerPresentation() {
        guard wantsDrawerVisible, isViewLoaded, view.window != nil,
              !drawerTransitionIsInProgress else { return }
        if let tabBarController, tabBarController.selectedViewController !== self { return }
        let drawer = ensureDrawer()
        guard let navigation = drawerNavigationController else { return }
        let detail = venueDetailNavigationController

        guard !hasUnrelatedPresentation(drawer: navigation, detail: detail),
              !waitForPresentationTransition(drawer: navigation, detail: detail) else { return }

        if usesOverlayPanels {
            if let detail, detail.presentingViewController != nil {
                drawerTransitionIsInProgress = true
                detail.dismiss(animated: false) { [weak self] in self?.finishDrawerTransition() }
            } else if navigation.presentingViewController != nil {
                saveDrawerDetent()
                drawerTransitionIsInProgress = true
                navigation.dismiss(animated: false) { [weak self] in
                    guard let self else { return }
                    self.finishDrawerTransition()
                }
            } else if overlayPanelController == nil {
                installOverlayPanels(with: drawer)
            }
            return
        }

        presentCompactDrawerIfNeeded(drawer, detail: detail)
    }

    private func hasUnrelatedPresentation(drawer: UIViewController, detail: UINavigationController?) -> Bool {
        var ancestor: UIViewController? = sheetHost
        while let controller = ancestor {
            if let presented = controller.presentedViewController,
               presented !== drawer, presented !== detail { return true }
            ancestor = controller.parent
        }
        if let presented = detailSheetHost.presentedViewController, presented !== detail { return true }
        if detail?.presentedViewController != nil || detail?.topViewController?.presentedViewController != nil { return true }
        if let presented = drawer.presentedViewController, presented !== detail { return true }
        return false
    }

    private func waitForPresentationTransition(drawer: UIViewController, detail: UIViewController?) -> Bool {
        guard let transition = detail?.transitionCoordinator ?? drawer.transitionCoordinator,
              drawer.isBeingPresented || drawer.isBeingDismissed
                || detail?.isBeingPresented == true || detail?.isBeingDismissed == true else { return false }
        drawerTransitionIsInProgress = true
        transition.animate(alongsideTransition: nil) { [weak self] _ in
            self?.finishDrawerTransition()
        }
        return true
    }

    private func presentCompactDrawerIfNeeded(_ drawer: NewMapDrawerViewController, detail: UINavigationController?) {
        removeOverlayPanels()
        guard let navigation = drawerNavigationController else { return }
        updateSheetDocking()
        if navigation.presentingViewController == nil {
            guard sheetHost.presentedViewController == nil else { return }
            let transitionDelegate = TabSheetTransitioningDelegate()
            transitionDelegate.sheetDelegate = self
            transitionDelegate.selectedDetentIdentifier = drawerDetent
            transitionDelegate.compactHeight = { [weak drawer] in drawer?.compactSheetHeight ?? 80 }
            transitionDelegate.isDocked = usesDockedSheet
            sheetTransitioningDelegate = transitionDelegate
            navigation.isModalInPresentation = true
            navigation.modalPresentationStyle = .custom
            navigation.transitioningDelegate = transitionDelegate
            drawerTransitionIsInProgress = true
            sheetHost.present(navigation, animated: false) { [weak self] in self?.finishDrawerTransition() }
        } else if let detail, detail.presentingViewController == nil, detailSheetHost.presentedViewController == nil {
            configureVenueNavigation()
            drawerTransitionIsInProgress = true
            detailSheetHost.present(detail, animated: true) { [weak self] in
                detail.presentationController?.delegate = self
                self?.finishDrawerTransition()
            }
        }
    }

    /// The same sheets serve both layouts; only their place on screen follows the width.
    private func updateSheetDocking() {
        let isDocked = usesDockedSheet
        drawerViewController?.configureMapControls(usesSidebar: isDocked)
        for navigation in [drawerNavigationController, venueDetailNavigationController] {
            // Apple Maps uses this width for its docked sheet.
            navigation?.dockedContentSize = isDocked ? CGSize(width: 400, height: view.bounds.height) : nil
            // Asking an unpresented controller for its presentation controller makes UIKit create a default one.
            guard navigation?.presentingViewController != nil,
                  let sheet = navigation?.presentationController as? TabSheetPresentationController,
                  sheet.isDocked != isDocked else { continue }
            sheet.animateChanges { sheet.isDocked = isDocked }
        }
    }

    private func configureVenueNavigation() {
        guard let navigationController = venueDetailNavigationController,
              let venue = navigationController.viewControllers.first as? VenueDetailController else { return }
        venue.mapToolbarItems = traitCollection.horizontalSizeClass == .regular ? makeMapToolbarItems() : []
        venue.showCloseButton = true
        venue.configureNavigationBar()
    }

    // MARK: - Public Methods

    private func showPlaceDetail(placeID: Place.ID) {
        guard !drawerTransitionIsInProgress else {
            pendingVenueID = placeID
            return
        }
        drawerViewController?.resignSearch()
        let venue = VenueDetailController(placeID: placeID, initialPlace: placesByID[placeID])
        venue.mapToolbarItems = makeMapToolbarItems()
        venue.coordinator = coordinator
        venue.userLocation = { [weak self] in self?.mapView.userLocation.location }
        venue.onClose = { [weak self] in self?.closePlaceDetail() }
        venue.onDidAppear = { [weak self] in self?.updateDrawerPresentation() }
        let detail = MapSheetNavigationController(rootViewController: venue)
        // Like Apple Maps, a place opens as its own sheet on top of the search sheet.
        let detailTransition = TabSheetTransitioningDelegate()
        detailTransition.sheetDelegate = self
        detailTransition.selectedDetentIdentifier = .medium
        detailTransition.isDocked = usesDockedSheet
        detailTransitioningDelegate = detailTransition
        detail.modalPresentationStyle = .custom
        detail.transitioningDelegate = detailTransition
        let existing = venueDetailNavigationController
        venueDetailNavigationController = detail
        if let existing, existing.presentingViewController != nil {
            drawerTransitionIsInProgress = true
            existing.dismiss(animated: false) { [weak self] in
                guard let self else { return }
                self.finishDrawerTransition()
            }
            return
        }
        if let overlay = overlayPanelController {
            configureVenueNavigation()
            overlay.showDetailPanel(with: detail, animated: true)
        } else {
            updateDrawerPresentation()
        }
    }

    private func closePlaceDetail() {
        guard let detail = venueDetailNavigationController else { return }
        clearVenueSelection()
        if let overlay = overlayPanelController {
            venueDetailNavigationController = nil
            overlay.dismissDetailPanel()
        } else {
            drawerTransitionIsInProgress = true
            detail.dismiss(animated: true) { [weak self] in
                guard let self else { return }
                if self.venueDetailNavigationController === detail {
                    self.venueDetailNavigationController = nil
                }
                self.finishDrawerTransition()
            }
        }
    }

    private func clearVenueSelection() {
        for annotation in mapView.selectedAnnotations where annotation is VenueAnnotation {
            mapView.deselectAnnotation(annotation, animated: true)
        }
    }
}

// MARK: - MKMapViewDelegate

extension FestivalMapViewController: MKMapViewDelegate {
    
    public func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
        
        guard let shape = overlay as? (MKShape & MKGeoJSONObject),
              let feature = currentFeatures.first(where: { $0.geometry.contains(where: { $0 == shape }) }) else {
            return MKOverlayRenderer(overlay: overlay)
        }
        
        let renderer: MKOverlayPathRenderer
        
        switch overlay {
        case is MKMultiPolygon:
            renderer = MKMultiPolygonRenderer(overlay: overlay)
        case is MKPolygon:
            renderer = MKPolygonRenderer(overlay: overlay)
        case is MKMultiPolyline:
            renderer = MKMultiPolylineRenderer(overlay: overlay)
        case is MKPolyline:
            renderer = MKPolylineRenderer(overlay: overlay)
        default:
            return MKOverlayRenderer(overlay: overlay)
        }
        
        feature.configure(overlayRenderer: renderer)
        
        return renderer
    }
    
    public func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        
        if annotation is MKUserLocation { return nil }
        
        if let venueAnnotation = annotation as? VenueAnnotation {
            
            var view = mapView.dequeueReusableAnnotationView(withIdentifier: "venueAnnotation") as? VenueAnnotationView
            
            if view == nil {
                view = VenueAnnotationView(annotation: venueAnnotation, reuseIdentifier: "venueAnnotation")
            }
            
            view?.annotation = venueAnnotation
            
            return view
        } else if let dorfAnnotation = annotation as? DorfAnnotation {
            
            var view = mapView.dequeueReusableAnnotationView(withIdentifier: "dorfAnnotation") as? DorfAnnotationView
            
            if view == nil {
                view = DorfAnnotationView(annotation: annotation, reuseIdentifier: "dorfAnnotation")
            }
            
            view?.annotation = dorfAnnotation
            
            return view
        } else if let toiletAnnotation = annotation as? ToiletAnnotation {
            
            var view = mapView.dequeueReusableAnnotationView(withIdentifier: "toiletAnnotation") as? ToiletAnnotationView
            
            if view == nil {
                view = ToiletAnnotationView(annotation: annotation, reuseIdentifier: "toiletAnnotation")
            }
            
            view?.annotation = toiletAnnotation
            
            return view
        } else if let medicalAnnotation = annotation as? MedicalServiceAnnotation {
            
            var view = mapView.dequeueReusableAnnotationView(withIdentifier: "medicalServiceAnnotation") as? MedicalServiceAnnotationView
            
            if view == nil {
                view = MedicalServiceAnnotationView(annotation: annotation, reuseIdentifier: "medicalServiceAnnotation")
            }
            
            view?.annotation = medicalAnnotation
            
            return view
        } else if let bikeAnnotation = annotation as? BikeAnnotation {
            
            var view = mapView.dequeueReusableAnnotationView(withIdentifier: "bikeAnnotation") as? BikeAnnotationView
            
            if view == nil {
                view = BikeAnnotationView(annotation: annotation, reuseIdentifier: "bikeAnnotation")
            }
            
            view?.annotation = bikeAnnotation
            
            return view
        } else if let ticketAnnotation = annotation as? TicketAnnotation {
            
            var view = mapView.dequeueReusableAnnotationView(withIdentifier: "ticketAnnotation") as? TicketAnnotationView
            
            if view == nil {
                view = TicketAnnotationView(annotation: annotation, reuseIdentifier: "ticketAnnotation")
            }
            
            view?.annotation = ticketAnnotation
            
            return view
        }
        
        return nil
    }
    
    public func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
        
        mapView.removeAnnotations(
            mapView.annotations.filter {
                !($0 is MKUserLocation) && !($0 is VenueAnnotation)
            }
        )
        
        showAnnotationsIfNeeded()
    }
    
    public func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
        
        if let venueAnnotation = view.annotation as? VenueAnnotation {
            showPlaceDetail(placeID: venueAnnotation.placeID)
        }
    }
}

// MARK: - UISheetPresentationControllerDelegate

extension FestivalMapViewController: UISheetPresentationControllerDelegate {

    public func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        if presentationController.presentedViewController === venueDetailNavigationController {
            venueDetailNavigationController = nil
            clearVenueSelection()
        }
        updateDrawerPresentation()
    }
    
    public func sheetPresentationControllerDidChangeSelectedDetentIdentifier(_ sheetPresentationController: UISheetPresentationController) {
        
        guard !usesOverlayPanels,
              sheetPresentationController.presentedViewController === drawerNavigationController else { return }
        if let detent = sheetPresentationController.selectedDetentIdentifier {
            drawerDetent = detent
        }
    }
    
}

// MARK: - FestivalMapDrawerDelegate

extension FestivalMapViewController: FestivalMapDrawerDelegate {
    
    func drawerDidSelectBooth(_ booth: DorfFeature) {
        
        if usesOverlayPanels {
            overlayPanelController?.setBasePanelState(.peek, animated: true)
            drawerViewController?.resignSearch()
            focusOnFeature(booth)
            return
        }

        // A docked sheet leaves the map visible beside it.
        if !usesDockedSheet, let sheet = (drawerNavigationController?.presentationController as? UISheetPresentationController) {
            sheet.animateChanges {
                sheet.selectedDetentIdentifier = .mapSearch
            }
        }

        focusOnFeature(booth)
    }

    func drawerDidSelectVenue(_ venue: FestivalPlaceRowUi) {
        
        if usesOverlayPanels {
            drawerViewController?.resignSearch()
            showPlaceDetail(placeID: venue.id)
            return
        }

        if !usesDockedSheet, let sheet = (drawerNavigationController?.presentationController as? UISheetPresentationController) {
            sheet.animateChanges {
                sheet.selectedDetentIdentifier = .mapSearch
            }
        }
        
        showPlaceDetail(placeID: venue.id)
    }
    
    func drawerDidSelectCategory() {
        guard let sheet = drawerNavigationController?.presentationController as? UISheetPresentationController,
              sheet.selectedDetentIdentifier == .mapSearch else { return }
        sheet.animateChanges {
            sheet.selectedDetentIdentifier = .medium
        }
    }

    func drawerDidBeginSearch() {
        
        if usesOverlayPanels {
            overlayPanelController?.setBasePanelState(.expanded, animated: true)
            return
        }
        
        if let sheet = (drawerNavigationController?.presentationController as? UISheetPresentationController) {
            sheet.animateChanges {
                sheet.selectedDetentIdentifier = .large
            }
        }
    }
}

/// Touches outside a sheet reach the map below.
private final class PassthroughView: UIView {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let view = super.hitTest(point, with: event)
        return view === self ? nil : view
    }
}

/// Defines where the map's sheets appear.
private final class MapSheetHostController: UIViewController {
    override func loadView() {
        view = PassthroughView()
        definesPresentationContext = true
    }

    nonisolated deinit {}
}

/// A navigation controller otherwise prefers the width its bar currently has, so a docked sheet would keep any width it once had.
private final class MapSheetNavigationController: UINavigationController {
    var dockedContentSize: CGSize? {
        didSet {
            guard dockedContentSize != oldValue else { return }
            super.preferredContentSize = dockedContentSize ?? .zero
        }
    }

    override var preferredContentSize: CGSize {
        get { dockedContentSize ?? super.preferredContentSize }
        set { super.preferredContentSize = newValue }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        // Otherwise the tab bar controller draws the sheet's toolbar items beside its vertical tab bar,
        // and the sheet's content keeps clear of that bar although the sheet is nowhere near it.
        if #available(iOS 27.3, *) { barContainerBehavior = .local }
    }
}
