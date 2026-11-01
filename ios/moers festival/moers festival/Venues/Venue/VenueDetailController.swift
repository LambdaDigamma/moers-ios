//
//  VenueDetailController.swift
//  moers festival
//
//  Created by Lennart Fischer on 07.05.22.
//  Copyright © 2022 Code for Niederrhein. All rights reserved.
//

import Core
import UIKit
import MapKit
import Events
import FactoryKit
import OSLog
import Pages
import SafariServices

public class VenueDetailController: UIViewController {
    @LazyInjected(\.locationEventService) var service
    public weak var coordinator: SharedCoordinator?
    public var showCloseButton = false
    public var onClose: (() -> Void)?
    public var onDidAppear: (() -> Void)?
    public var presentationContext: VenueDetailPresentationContext
    var mapToolbarItems: [UIBarButtonItem] = []
    let placeID: Place.ID
    private let viewModel: VenueDetailViewModel
    private let loadRemoteData: Bool
    private var loadTask: Task<Void, Never>?
    private var informationTask: Task<Void, Never>?
    private var dataSource: UICollectionViewDiffableDataSource<VenueDetailSection, VenueDetailItem>!
    private var eventsByID: [Event.ID: EventListItemViewModel] = [:]
    private var sectionTitles: [VenueDetailSection: String] = [:]
    private let logger = Logger(subsystem: "de.okfn.niederrhein.moers-festival", category: "VenueDetail")

    private lazy var collectionView: UICollectionView = {
        var configuration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
        configuration.headerMode = .supplementary
        configuration.backgroundColor = .clear
        let collection = UICollectionView(frame: .zero, collectionViewLayout: UICollectionViewCompositionalLayout.list(using: configuration))
        collection.translatesAutoresizingMaskIntoConstraints = false
        collection.backgroundColor = .clear
        collection.delegate = self
        collection.accessibilityIdentifier = "FestivalVenueDetails"
        return collection
    }()

    public init(
        placeID: Place.ID,
        presentationContext: VenueDetailPresentationContext = .automatic,
        initialPlace: Place? = nil,
        loadRemoteData: Bool = true
    ) {
        self.placeID = placeID
        self.presentationContext = presentationContext
        self.viewModel = VenueDetailViewModel(placeID: placeID, initialPlace: initialPlace)
        self.loadRemoteData = loadRemoteData
        super.init(nibName: nil, bundle: nil)
        viewModel.onChange = { [weak self] in self?.reloadContent() }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground
        view.addSubview(collectionView)
        NSLayoutConstraint.activate([
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        setupDataSource()
        configureNavigationBar()
        reloadContent()
        if loadRemoteData { loadData() }
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        toolbarItems = mapToolbarItems
        navigationController?.setToolbarHidden(mapToolbarItems.isEmpty, animated: false)
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        onDidAppear?()
    }

    public func configureNavigationBar() {
        toolbarItems = mapToolbarItems
        navigationController?.setToolbarHidden(mapToolbarItems.isEmpty, animated: false)
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.rightBarButtonItem = showCloseButton
            ? UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in self?.close() }) : nil
        if #available(iOS 27, *) {
            navigationItem.navigationBarMinimization.minimizationBehavior = .never
        }
    }

    public func loadData() {
        loadTask?.cancel()
        let service = service
        let id = placeID
        loadTask = Task { [weak self] in
            do {
                let place = try await service.showVenue(id: id)
                guard !Task.isCancelled else { return }
                self?.viewModel.updatePlace(place)
            } catch {
                guard !Task.isCancelled else { return }
                self?.logger.error("Venue request failed: \(error.localizedDescription)")
            }
        }
    }

    private func setupDataSource() {
        let registration = UICollectionView.CellRegistration<UICollectionViewListCell, VenueDetailItem> { [weak self] cell, _, item in
            guard let self else { return }
            var content = UIListContentConfiguration.subtitleCell()
            content.textProperties.numberOfLines = 0
            content.secondaryTextProperties.numberOfLines = 0
            cell.accessories = []
            cell.accessibilityTraits = .staticText
            switch item {
            case .summary:
                content.text = self.viewModel.name
                content.textProperties.font = .preferredFont(forTextStyle: .title2)
                content.secondaryText = [self.viewModel.addressLine1, self.viewModel.addressLine2].compactMap { $0 }.joined(separator: "\n")
            case .directions:
                content.text = String(localized: "Get directions")
                content.image = UIImage(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                content.imageProperties.tintColor = .tintColor
                cell.accessibilityTraits = .button
            case .information:
                content.text = String(localized: "More information")
                content.image = UIImage(systemName: "text.alignleft")
                cell.accessories = [.disclosureIndicator()]
                cell.accessibilityTraits = .button
            case .event(let id):
                guard let event = self.eventsByID[id] else { return }
                content.text = event.title
                content.textProperties.font = .preferredFont(forTextStyle: .headline)
                content.secondaryText = self.scheduleText(event)
                cell.accessories = [.disclosureIndicator()]
                cell.accessibilityTraits = .button
            }
            cell.contentConfiguration = content
        }
        let header = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { [weak self] cell, _, indexPath in
            guard let self, let section = self.dataSource.sectionIdentifier(for: indexPath.section) else { return }
            var content = UIListContentConfiguration.groupedHeader()
            content.text = self.sectionTitles[section]
            content.textProperties.font = .preferredFont(forTextStyle: .headline)
            content.textProperties.numberOfLines = 0
            cell.contentConfiguration = content
            cell.accessibilityTraits.insert(.header)
        }
        dataSource = .init(collectionView: collectionView) { collection, indexPath, item in
            collection.dequeueConfiguredReusableCell(using: registration, for: indexPath, item: item)
        }
        dataSource.supplementaryViewProvider = { collection, _, indexPath in
            collection.dequeueConfiguredReusableSupplementary(using: header, for: indexPath)
        }
    }

    private func reloadContent() {
        guard isViewLoaded, let dataSource else { return }
        navigationItem.title = viewModel.name.isEmpty ? String(localized: "Venues") : viewModel.name
        eventsByID = Dictionary(viewModel.events.compactMap { event in event.eventID.map { ($0, event) } }, uniquingKeysWith: { _, last in last })
        var snapshot = NSDiffableDataSourceSnapshot<VenueDetailSection, VenueDetailItem>()
        sectionTitles = [:]
        snapshot.appendSections([.summary])
        snapshot.appendItems([.summary], toSection: .summary)
        if let point = viewModel.point, point.latitude != 0, point.longitude != 0 {
            snapshot.appendItems([.directions], toSection: .summary)
        }
        var seen = Set<Event.ID>()
        for section in EventListSectionBuilder().sections(for: viewModel.events) {
            let ids = section.events.compactMap(\.eventID).filter { seen.insert($0).inserted }
            guard !ids.isEmpty else { continue }
            let key = VenueDetailSection.program(section.id)
            snapshot.appendSections([key])
            sectionTitles[key] = section.title
            snapshot.appendItems(ids.map(VenueDetailItem.event), toSection: key)
        }
        if viewModel.pageID != nil {
            snapshot.appendSections([.information])
            snapshot.appendItems([.information], toSection: .information)
        }
        let previous = Set(dataSource.snapshot().itemIdentifiers)
        snapshot.reconfigureItems(snapshot.itemIdentifiers.filter { previous.contains($0) })
        dataSource.apply(snapshot, animatingDifferences: false)
    }

    private func scheduleText(_ event: EventListItemViewModel) -> String? {
        switch event.timeDisplayMode {
        case .none: return nil
        case .live: return String(localized: "Live")
        case .date: return event.startDate?.formatted(date: .abbreviated, time: .omitted)
        case .range:
            guard let range = event.dateRange else { return nil }
            return "\(range.lowerBound.formatted(date: .omitted, time: .shortened)) – \(range.upperBound.formatted(date: .omitted, time: .shortened))"
        case .relative:
            return event.startDate?.formatted(date: .omitted, time: .shortened)
        }
    }

    public func onSelectEvent(eventID: Event.ID) { coordinator?.showEventDetail(eventID: eventID, from: self) }

    private func close() {
        if let onClose { onClose() } else { dismiss(animated: true) }
    }

    private func showInformation(pageID: Pages.Page.ID) {
        informationTask?.cancel()
        let service = Container.shared.pageRepository().service
        informationTask = Task { [weak self] in
            do {
                let page = try await service.show(for: pageID, cacheMode: .cached).data
                guard !Task.isCancelled, let self else { return }
                let address = page.resourceUrl ?? page.slug.map { "https://moers.app/\($0)" }
                guard let address, let url = URL(string: address), ["http", "https"].contains(url.scheme) else {
                    showInformationError()
                    return
                }
                present(SFSafariViewController(url: url), animated: true)
            } catch {
                guard !Task.isCancelled else { return }
                self?.showInformationError()
            }
        }
    }

    private func showInformationError() {
        let alert = UIAlertController(title: String(localized: "Content unavailable"), message: nil, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: String(localized: "OK"), style: .default))
        present(alert, animated: true)
    }

    nonisolated deinit {
        loadTask?.cancel()
        informationTask?.cancel()
    }
}

extension VenueDetailController: UICollectionViewDelegate {
    public func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let item = dataSource.itemIdentifier(for: indexPath) else { return }
        collectionView.deselectItem(at: indexPath, animated: true)
        switch item {
        case .event(let id): onSelectEvent(eventID: id)
        case .directions:
            guard let point = viewModel.point else { return }
            let item = MKMapItem(placemark: MKPlacemark(coordinate: point.toCoordinate()))
            item.name = viewModel.name
            item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
        case .information:
            guard let pageID = viewModel.pageID else { return }
            showInformation(pageID: pageID)
        case .summary: break
        }
    }
}
