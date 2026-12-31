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
    public var onEntriesLoaded: (([Entry]) -> Void)?
    public var onLocationDetail: ((_ location: Location, _ detail: UIViewController, _ userInitiated: Bool) -> Void)?
    var entriesTask: Task<Void, Never>?
    var camerasTask: Task<Void, Never>?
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
    private var hidesSideTabs = false
    private var pendingSearchFocus = false
    private var suspensionCompletions: [() -> Void] = []

    public init(
        mapViewController: MapViewController = MapViewController(),
        searchViewController: SearchDrawerViewController = SearchDrawerViewController(),
        panelNavigationController: UINavigationController? = nil
    ) {
        self.mapViewController = mapViewController
        self.searchViewController = searchViewController
        self.panelNavigationController = panelNavigationController ?? UINavigationController()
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
        updatePanelPresentation()
    }

    public override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: nil) { [weak self] _ in
            self?.updateSheetLayout()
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
        searchSheet.setDetent(detent, animated: animated)
        wantsPanelVisible = true
        updatePanelPresentation(animated: animated)
    }

    func showLocation(_ location: Location, fromCluster: Bool = false, userInitiated: Bool = true, animated: Bool = true) {
        guard selectedLocation !== location || detailSheet.panel == nil else { return }
        if !fromCluster {
            clusterSheet.panel = nil
            clusterCoordinate = nil
        }
        let detail = DetailViewController()
        detail.coordinator = coordinator
        detail.container = self
        detail.selectedLocation = location
        if let selectedLocation { mapViewController.restoreClustering(for: selectedLocation) }
        selectedLocation = location
        mapViewController.selectLocation(location, animated: animated)
        showOverlay(detail, in: detailSheet, animated: animated)
        onLocationDetail?(location, detail, userInitiated)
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
        updateSideTabs(visible: visible, animated: animated)
        updateSheetLayout()

        // UIKit must finish removing the top sheet before a tab or width change can move its presenter.
        if let host = sheets.reversed().first(where: { host in
            guard let presented = host.presentedPanel else { return false }
            let changeBar = (presented.modalPresentationStyle == .formSheet) != usesSystemSheet(host)
            return leaving || changeBar || !shouldPresent(host) || presented !== host.panel
        }), let presenter = host.presentedPanel?.presentingViewController {
            isTransitioning = true
            presenter.dismiss(animated: animated && !leaving && host.panel == nil) { [weak self] in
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
            $0.panel != nil && $0.presentedPanel == nil && shouldPresent($0)
        }) {
            presentSheet(in: host, animated: animated)
        } else {
            focusSearchIfNeeded()
        }
    }

    private func presentSheet(in host: MapSheetHostController, animated: Bool) {
        guard let panel = host.panel, host.viewIfLoaded?.window != nil else { return }
        isTransitioning = true
        let systemSheet = usesSystemSheet(host)
        if host !== searchSheet {
            let close = UIBarButtonItem(barButtonSystemItem: .close, target: self, action: #selector(closeOverlay))
            close.accessibilityIdentifier = "MapSheetCloseButton"
            if let detail = panel.viewControllers.first as? DetailViewController {
                host.transition.compactHeight = systemSheet ? 76 : 104
                detail.configureBar(close: close, vertical: systemSheet)
            } else {
                let item = panel.viewControllers.first?.navigationItem
                item?.leftBarButtonItem = systemSheet ? close : nil
                item?.rightBarButtonItem = systemSheet ? nil : close
            }
        }
        host.presentPanel(panel, systemSheet: systemSheet, animated: animated && host !== searchSheet) { [weak self] in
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
        // MapKit centers within its margins. Applying another offset would move the pin twice.
        mapViewController.updateMargins(around: panel)
        mapViewController.map.setCenter(coordinate, animated: animated)
    }

    func updateSheetLayout() {
        // Below 104 pt UIKit floats the sheet behind the tabs. Keep the sheet attached and
        // take the excess out of the bottom inset while the top sheet shows just its title row.
        var minimum: CGFloat = 0
        if #available(iOS 26, *), hasBottomPhoneControls, !usesWideLayout { minimum = 104 }
        let measured = searchViewController.compactSheetHeight
        let height = max(minimum, measured)
        let active = sheets.last { $0.panel != nil }
        let detent = active?.sheet?.selectedDetentIdentifier ?? active?.transition.selectedDetentIdentifier
        let row = active === searchSheet ? measured : active?.compactTitleHeight ?? minimum
        let inset = detent == MapSheetPresentationController.compactDetent ? min(0, row - minimum) : 0
        if abs(additionalSafeAreaInsets.bottom - inset) > 0.5 { additionalSafeAreaInsets.bottom = inset }
        if let panel = active?.presentedPanel?.viewIfLoaded, panel.window != nil {
            mapViewController.updateMargins(around: panel)
        } else if usesSidebar {
            mapViewController.updateMargins(around: nil)
        }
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

    public func loadData() {
        locations.removeAll()
        loadLocations()
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}

private extension MapContainerViewController {
    var hasSideBar: Bool {
        guard #available(iOS 27.1, *), traitCollection.userInterfaceIdiom == .phone else { return false }
        return traitCollection.verticalBarEdge != .unspecified
    }

    var usesVerticalBar: Bool { hasSideBar && !usesWideLayout }

    func updateSideTabs(visible: Bool, animated: Bool) {
        guard #available(iOS 27.1, *), let tabBarController else { return }
        let hidden = visible && usesVerticalBar && (detailSheet.panel != nil || clusterSheet.panel != nil)
        guard hidden != hidesSideTabs else { return }
        hidesSideTabs = hidden
        tabBarController.setTabBarHidden(hidden, animated: animated)
    }

    func usesSystemSheet(_ host: MapSheetHostController) -> Bool {
        host !== searchSheet && usesVerticalBar
    }

    func shouldPresent(_ host: MapSheetHostController) -> Bool {
        if host === searchSheet { return !usesSidebar }
        // The tab controller presents one vertical bar at a time. Keep a covered group's
        // controller and scroll position for when the place above it closes.
        return !usesVerticalBar || !host.isCovered
    }

    @available(iOS 26, *)
    var hasBottomPhoneControls: Bool {
        guard traitCollection.userInterfaceIdiom == .phone, let window = view.window else { return false }
        // A tab accessory stays at the bottom even when the tabs move to the side.
        if hasSideBar { return !hidesSideTabs && tabBarController?.bottomAccessory != nil }
        return view.safeAreaInsets.bottom > window.safeAreaInsets.bottom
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
        updateSheetLayout()
        if host === searchSheet, sheet.selectedDetentIdentifier == MapSheetPresentationController.compactDetent {
            searchViewController.searchController.searchBar.resignFirstResponder()
        }
    }
}

#Preview {
    MapContainerViewController()
}
