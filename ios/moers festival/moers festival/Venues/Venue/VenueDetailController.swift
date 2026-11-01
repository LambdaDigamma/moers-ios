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
import SwiftUI
import Events
import FactoryKit
import OSLog
import Pages
import SafariServices

public class VenueDetailController: UIViewController {
    @LazyInjected(\.locationEventService) var service
    public weak var coordinator: SharedCoordinator?
    public var showCloseButton = false {
        didSet { if isViewLoaded { configureNavigationBar() } }
    }
    public var onClose: (() -> Void)?
    public var onDidAppear: (() -> Void)?
    public var presentationContext: VenueDetailPresentationContext
    /// The user's current position, used for the distance in the ribbon.
    var userLocation: (() -> CLLocation?)?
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
    private let titleView = VenueTitleView()

    private lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewCompositionalLayout { [weak self] index, environment in
            self?.layoutSection(at: index, environment: environment)
        }
        let collection = UICollectionView(frame: .zero, collectionViewLayout: layout)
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
        navigationController?.setNavigationBarHidden(false, animated: animated)
        toolbarItems = mapToolbarItems
        navigationController?.setToolbarHidden(mapToolbarItems.isEmpty, animated: false)
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        onDidAppear?()
    }

    public func configureNavigationBar() {
        // On the map the sheet or sidebar provides the background, elsewhere the screen has to supply it.
        view.backgroundColor = showCloseButton ? .clear : .systemGroupedBackground
        toolbarItems = mapToolbarItems
        navigationController?.setToolbarHidden(mapToolbarItems.isEmpty, animated: false)
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.titleView = titleView
        let share = UIBarButtonItem(
            title: String(localized: "Share"),
            image: UIImage(systemName: "square.and.arrow.up"),
            primaryAction: UIAction { [weak self] _ in self?.share() }
        )
        share.accessibilityIdentifier = "VenueShare"
        if showCloseButton {
            // Like Apple Maps: share on the leading edge, close on the trailing edge.
            let close = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in self?.close() })
            close.accessibilityIdentifier = "VenueClose"
            navigationItem.leftBarButtonItem = share
            navigationItem.rightBarButtonItem = close
        } else {
            navigationItem.leftBarButtonItem = nil
            navigationItem.rightBarButtonItem = share
        }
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

    // MARK: - Layout

    private func layoutSection(at index: Int, environment: NSCollectionLayoutEnvironment) -> NSCollectionLayoutSection? {
        guard let section = dataSource?.sectionIdentifier(for: index) else { return nil }
        switch section {
        case .header:
            let item = NSCollectionLayoutItem(layoutSize: .init(widthDimension: .fractionalWidth(1), heightDimension: .estimated(60)))
            let group = NSCollectionLayoutGroup.vertical(layoutSize: .init(widthDimension: .fractionalWidth(1), heightDimension: .estimated(60)), subitems: [item])
            group.interItemSpacing = .fixed(16)
            let layout = NSCollectionLayoutSection(group: group)
            layout.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 16, bottom: 8, trailing: 16)
            return layout
        case .program, .details:
            var configuration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
            configuration.headerMode = sectionTitles[section] == nil ? .none : .supplementary
            configuration.backgroundColor = .clear
            return NSCollectionLayoutSection.list(using: configuration, layoutEnvironment: environment)
        }
    }

    // MARK: - Data source

    private func setupDataSource() {
        let headerCell = UICollectionView.CellRegistration<UICollectionViewCell, VenueDetailItem> { [weak self] cell, _, item in
            guard let self else { return }
            cell.backgroundConfiguration = .clear()
            cell.contentView.subviews.forEach { $0.removeFromSuperview() }
            let content: UIView
            switch item {
            case .actions:
                let view = VenueActionsView()
                view.configure(with: self.actions())
                content = view
            default:
                let view = VenueRibbonView()
                view.configure(with: self.ribbonItems())
                content = view
            }
            content.translatesAutoresizingMaskIntoConstraints = false
            cell.contentView.addSubview(content)
            NSLayoutConstraint.activate([
                content.topAnchor.constraint(equalTo: cell.contentView.topAnchor),
                content.bottomAnchor.constraint(equalTo: cell.contentView.bottomAnchor),
                content.leadingAnchor.constraint(equalTo: cell.contentView.leadingAnchor),
                content.trailingAnchor.constraint(equalTo: cell.contentView.trailingAnchor)
            ])
        }
        let eventCell = UICollectionView.CellRegistration<UICollectionViewListCell, Event.ID> { [weak self] cell, _, id in
            guard let event = self?.eventsByID[id] else { return }
            // The same row the programme uses.
            cell.contentConfiguration = UIHostingConfiguration {
                EventListItem(viewModel: event)
            }
            .margins(.horizontal, 16)
            .margins(.vertical, 12)
            cell.accessories = []
            cell.accessibilityTraits = .button
            cell.accessibilityIdentifier = "Event-Row-\(id)"
        }
        let detailCell = UICollectionView.CellRegistration<UICollectionViewListCell, VenueDetailItem> { [weak self] cell, _, item in
            guard let self else { return }
            cell.accessories = []
            cell.accessibilityTraits = .staticText
            switch item {
            case .address:
                cell.contentConfiguration = Self.valueRow(
                    label: String(localized: "Address"),
                    value: [self.viewModel.addressLine1, self.viewModel.addressLine2].compactMap { $0 }.joined(separator: "\n")
                )
            case .coordinates:
                cell.contentConfiguration = Self.valueRow(label: String(localized: "Coordinates"), value: self.coordinateText() ?? "")
            case .phone:
                cell.contentConfiguration = Self.valueRow(label: String(localized: "Phone"), value: self.viewModel.phone ?? "", isAction: true)
                cell.accessibilityTraits = .button
            case .website:
                cell.contentConfiguration = Self.valueRow(label: String(localized: "Website"), value: self.viewModel.website?.host() ?? "", isAction: true)
                cell.accessibilityTraits = .button
            case .openInMaps:
                var content = UIListContentConfiguration.cell()
                content.text = String(localized: "Open in Maps")
                content.image = UIImage(systemName: "map")
                content.textProperties.color = .tintColor
                content.imageProperties.tintColor = .tintColor
                cell.contentConfiguration = content
                cell.accessibilityTraits = .button
            case .actions, .ribbon, .event:
                break
            }
        }
        let header = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { [weak self] cell, _, indexPath in
            guard let self, let section = self.dataSource.sectionIdentifier(for: indexPath.section) else { return }
            var content = UIListContentConfiguration.prominentInsetGroupedHeader()
            content.text = self.sectionTitles[section]
            content.textProperties.numberOfLines = 0
            cell.contentConfiguration = content
            cell.accessibilityTraits.insert(.header)
        }
        dataSource = .init(collectionView: collectionView) { collection, indexPath, item in
            switch item {
            case .actions, .ribbon:
                return collection.dequeueConfiguredReusableCell(using: headerCell, for: indexPath, item: item)
            case .event(let id):
                return collection.dequeueConfiguredReusableCell(using: eventCell, for: indexPath, item: id)
            default:
                return collection.dequeueConfiguredReusableCell(using: detailCell, for: indexPath, item: item)
            }
        }
        dataSource.supplementaryViewProvider = { collection, _, indexPath in
            collection.dequeueConfiguredReusableSupplementary(using: header, for: indexPath)
        }
    }

    /// A label on the leading side and its value on the trailing side, like the detail rows in Apple Maps.
    private static func valueRow(label: String, value: String, isAction: Bool = false) -> UIContentConfiguration {
        UIHostingConfiguration {
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                Text(label)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 8)
                Text(value)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(isAction ? Color.accentColor : Color.primary)
            }
        }
        .margins(.horizontal, 16)
        .margins(.vertical, 12)
    }

    private func reloadContent() {
        guard isViewLoaded, let dataSource else { return }
        let name = viewModel.name.isEmpty ? String(localized: "Venues") : viewModel.name
        navigationItem.title = name
        titleView.configure(title: name, subtitle: String(localized: "Venue"))
        eventsByID = Dictionary(viewModel.events.compactMap { event in event.eventID.map { ($0, event) } }, uniquingKeysWith: { _, last in last })
        var snapshot = NSDiffableDataSourceSnapshot<VenueDetailSection, VenueDetailItem>()
        sectionTitles = [:]
        snapshot.appendSections([.header])
        snapshot.appendItems([.actions], toSection: .header)
        if !ribbonItems().isEmpty { snapshot.appendItems([.ribbon], toSection: .header) }
        var seen = Set<Event.ID>()
        for section in EventListSectionBuilder().sections(for: viewModel.events) {
            let ids = section.events.compactMap(\.eventID).filter { seen.insert($0).inserted }
            guard !ids.isEmpty else { continue }
            let key = VenueDetailSection.program(section.id)
            snapshot.appendSections([key])
            sectionTitles[key] = section.title
            snapshot.appendItems(ids.map(VenueDetailItem.event), toSection: key)
        }
        var details: [VenueDetailItem] = []
        if viewModel.addressLine1 != nil || viewModel.addressLine2 != nil { details.append(.address) }
        if hasLocation { details.append(.coordinates) }
        if viewModel.phone != nil { details.append(.phone) }
        if viewModel.website != nil { details.append(.website) }
        if hasLocation { details.append(.openInMaps) }
        if !details.isEmpty {
            snapshot.appendSections([.details])
            sectionTitles[.details] = String(localized: "Details")
            snapshot.appendItems(details, toSection: .details)
        }
        let previous = Set(dataSource.snapshot().itemIdentifiers)
        snapshot.reconfigureItems(snapshot.itemIdentifiers.filter { previous.contains($0) })
        dataSource.apply(snapshot, animatingDifferences: false)
    }

    // MARK: - Content

    private var hasLocation: Bool {
        guard let point = viewModel.point else { return false }
        return point.latitude != 0 && point.longitude != 0
    }

    private func actions() -> [VenueActionsView.Action] {
        var actions: [VenueActionsView.Action] = []
        if hasLocation {
            actions.append(.init(title: String(localized: "Directions"), symbol: "figure.walk") { [weak self] in self?.openDirections() })
        }
        if let phone = viewModel.phone, let url = URL(string: "tel:" + phone.filter { $0.isNumber || $0 == "+" }) {
            actions.append(.init(title: String(localized: "Call"), symbol: "phone.fill") { UIApplication.shared.open(url) })
        }
        if let website = viewModel.website {
            actions.append(.init(title: String(localized: "Website"), symbol: "safari.fill") { [weak self] in
                self?.present(SFSafariViewController(url: website), animated: true)
            })
        }
        if let pageID = viewModel.pageID {
            actions.append(.init(title: String(localized: "Info"), symbol: "info.circle.fill") { [weak self] in self?.showInformation(pageID: pageID) })
        }
        return actions
    }

    private func ribbonItems() -> [VenueRibbonView.Item] {
        var items: [VenueRibbonView.Item] = []
        let events = viewModel.events
        if !events.isEmpty {
            items.append(.init(caption: String(localized: "Events"), value: events.count.formatted()))
            let now = Date()
            if let next = events
                .filter({ $0.startDate != nil && ($0.endDate ?? $0.startDate ?? now) > now })
                .min(by: { ($0.startDate ?? .distantFuture) < ($1.startDate ?? .distantFuture) }) {
                let value = next.isActive(at: now)
                    ? String(localized: "Live")
                    : (next.startDate?.formatted(.dateTime.weekday(.abbreviated).hour().minute()) ?? "")
                items.append(.init(caption: String(localized: "Next"), value: value, valueColor: next.isActive(at: now) ? .systemRed : .label))
            }
        }
        if let point = viewModel.point, hasLocation, let location = userLocation?() {
            let meters = location.distance(from: CLLocation(latitude: point.latitude, longitude: point.longitude))
            items.append(.init(caption: String(localized: "Distance"), value: Measurement(value: meters, unit: UnitLength.meters).formatted(.measurement(width: .abbreviated, usage: .road))))
        }
        return items
    }

    private func coordinateText() -> String? {
        guard let point = viewModel.point, hasLocation else { return nil }
        func part(_ value: Double, positive: String, negative: String) -> String {
            "\(abs(value).formatted(.number.precision(.fractionLength(5))))° \(value >= 0 ? positive : negative)"
        }
        let east = String(localized: "coordinates.east", defaultValue: "E")
        return "\(part(point.latitude, positive: "N", negative: "S")), \(part(point.longitude, positive: east, negative: "W"))"
    }

    // MARK: - Actions

    public func onSelectEvent(eventID: Event.ID) { coordinator?.showEventDetail(eventID: eventID, from: self) }

    private func close() {
        if let onClose { onClose() } else { dismiss(animated: true) }
    }

    private func mapItem() -> MKMapItem? {
        guard let point = viewModel.point, hasLocation else { return nil }
        let item = MKMapItem(placemark: MKPlacemark(coordinate: point.toCoordinate()))
        item.name = viewModel.name
        return item
    }

    private func openDirections() {
        mapItem()?.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
    }

    private func share() {
        var items: [Any] = [viewModel.name]
        if let point = viewModel.point, hasLocation {
            var components = URLComponents(string: "https://maps.apple.com/")
            components?.queryItems = [
                URLQueryItem(name: "ll", value: "\(point.latitude),\(point.longitude)"),
                URLQueryItem(name: "q", value: viewModel.name)
            ]
            if let url = components?.url { items.append(url) }
        }
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        controller.popoverPresentationController?.barButtonItem = navigationItem.leftBarButtonItem ?? navigationItem.rightBarButtonItem
        present(controller, animated: true)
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
    public func collectionView(_ collectionView: UICollectionView, shouldSelectItemAt indexPath: IndexPath) -> Bool {
        switch dataSource.itemIdentifier(for: indexPath) {
        case .event, .phone, .website, .openInMaps: return true
        default: return false
        }
    }

    public func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let item = dataSource.itemIdentifier(for: indexPath) else { return }
        collectionView.deselectItem(at: indexPath, animated: true)
        switch item {
        case .event(let id): onSelectEvent(eventID: id)
        case .phone:
            if let phone = viewModel.phone, let url = URL(string: "tel:" + phone.filter({ $0.isNumber || $0 == "+" })) {
                UIApplication.shared.open(url)
            }
        case .website:
            if let website = viewModel.website { present(SFSafariViewController(url: website), animated: true) }
        case .openInMaps:
            mapItem()?.openInMaps()
        default: break
        }
    }
}

/// Two centered lines for the navigation bar: the place name and its kind.
private final class VenueTitleView: UIStackView {
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()

    init() {
        super.init(frame: .zero)
        axis = .vertical
        alignment = .center
        spacing = 0
        titleLabel.font = UIFontMetrics(forTextStyle: .title3).scaledFont(for: .systemFont(ofSize: 20, weight: .semibold))
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.7
        titleLabel.textAlignment = .center
        subtitleLabel.font = .preferredFont(forTextStyle: .footnote)
        subtitleLabel.adjustsFontForContentSizeCategory = true
        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.textAlignment = .center
        addArrangedSubview(titleLabel)
        addArrangedSubview(subtitleLabel)
        isAccessibilityElement = true
        accessibilityTraits = .header
    }

    required init(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(title: String, subtitle: String) {
        titleLabel.text = title
        subtitleLabel.text = subtitle
        accessibilityLabel = "\(title), \(subtitle)"
    }

    nonisolated deinit {}
}
