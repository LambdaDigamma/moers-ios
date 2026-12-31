import EFAAPI
import UIKit

final class TripOptionsViewController: UICollectionViewController {
    nonisolated enum Scope {
        case all, time, filters
    }

    private nonisolated enum Section: Hashable {
        case time, routes, accessibility, reset
    }
    private nonisolated enum Item: Hashable {
        case time, route, changes, speed, modes, allModes, mode(TripTransportGroup)
        case wheelchair, stairs, reset
    }

    private let scope: Scope
    private var draft: TripSearchOptions
    private var showsModes = false
    private let onDone: (TripSearchOptions) -> Void
    private var source: UICollectionViewDiffableDataSource<Section, Item>!

    init(options: TripSearchOptions, scope: Scope = .all, onDone: @escaping (TripSearchOptions) -> Void) {
        self.scope = scope
        draft = options
        self.onDone = onDone
        super.init(collectionViewLayout: TransitList.layout(appearance: .insetGrouped) { index, list in
            if index == (scope == .filters ? 1 : 2) { list.headerMode = .supplementary }
        })
        switch scope {
        case .all: title = String(localized: "Time and options", bundle: .module)
        case .filters: title = String(localized: "Route options", bundle: .module)
        case .time: title = String(localized: "Date and time", bundle: .module)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        if scope == .time {
            navigationController?.preferredContentSize = CGSize(width: 460, height: 370)
            navigationController?.sheetPresentationController?.detents = [.medium(), .large()]
        }
        collectionView.accessibilityIdentifier = "transit.options.list"
        collectionView.backgroundColor = .systemGroupedBackground
        collectionView.selfSizingInvalidation = .enabledIncludingConstraints
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
        navigationItem.leftBarButtonItem?.accessibilityIdentifier = "transit.options.cancel"
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in
            guard let self else { return }
            dismiss(animated: true) { [onDone, draft] in onDone(draft) }
        })
        navigationItem.rightBarButtonItem?.accessibilityIdentifier = "transit.options.done"
        let timeCell = UICollectionView.CellRegistration<TripTimeCell, Item> { [weak self] cell, _, _ in
            cell.apply(self?.draft.date, allowsNow: self?.scope != .time)
            cell.changed = { [weak self] in self?.draft.date = $0 }
        }
        let choices = UICollectionView.CellRegistration<TripChoiceCell, Item> { [weak self] cell, _, item in
            self?.configureChoice(cell, for: item)
        }
        let row = UICollectionView.CellRegistration<UICollectionViewListCell, Item> { [weak self] cell, _, item in
            self?.configure(cell, for: item)
        }
        source = UICollectionViewDiffableDataSource(collectionView: collectionView) { collection, indexPath, item in
            switch item {
            case .time: collection.dequeueConfiguredReusableCell(using: timeCell, for: indexPath, item: item)
            case .route, .changes, .speed: collection.dequeueConfiguredReusableCell(using: choices, for: indexPath, item: item)
            default: collection.dequeueConfiguredReusableCell(using: row, for: indexPath, item: item)
            }
        }
        source.supplementaryViewProvider = TransitList.headers { _ in String(localized: "Accessibility", bundle: .module) }
        render(animated: false)
    }

    private func render(animated: Bool, reset: Bool = false) {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        if scope != .filters {
            snapshot.appendSections([.time])
            snapshot.appendItems([.time], toSection: .time)
        }
        if scope != .time {
            snapshot.appendSections([.routes, .accessibility, .reset])
            snapshot.appendItems([.route, .changes, .speed, .modes], toSection: .routes)
            if showsModes {
                snapshot.appendItems([.allModes] + TripTransportGroup.allCases.map(Item.mode), toSection: .routes)
            }
            snapshot.appendItems([.wheelchair, .stairs], toSection: .accessibility)
            snapshot.appendItems([.reset], toSection: .reset)
        }
        let existing = Set(source.snapshot().itemIdentifiers)
        snapshot.reconfigureItems(snapshot.itemIdentifiers.filter { existing.contains($0) && (reset || $0 != .time) })
        source.apply(snapshot, animatingDifferences: animated && !UIAccessibility.isReduceMotionEnabled)
    }

    private func configure(_ cell: UICollectionViewListCell, for item: Item) {
        cell.accessories = []
        cell.accessibilityTraits = .button
        cell.accessibilityIdentifier = nil
        cell.accessibilityValue = nil
        var content = UIListContentConfiguration.cell()
        content.textProperties.numberOfLines = 0
        content.imageProperties.tintColor = .secondaryLabel
        let config = draft.configuration
        switch item {
        case .modes:
            content = .subtitleCell()
            content.text = String(localized: "Transport modes", bundle: .module)
            let selected = TripTransportGroup.allCases.filter { !$0.modes.isDisjoint(with: config.includedMeans) }
            content.secondaryText = selected.isEmpty ? String(localized: "All", bundle: .module) : selected.map(\.name).formatted(.list(type: .and))
            content.secondaryTextProperties.numberOfLines = 0
            content.secondaryTextProperties.color = .secondaryLabel
            cell.accessibilityIdentifier = "transit.options.modes"
            cell.accessories = [TransitList.disclosure(expanded: showsModes)]
        case .mode(let group):
            content.image = UIImage(systemName: group.symbol)
            content.text = group.name
            cell.accessibilityIdentifier = "transit.options.mode.\(group)"
            mark(cell, selected: !group.modes.isDisjoint(with: config.includedMeans))
        case .allModes:
            content.text = String(localized: "All modes", bundle: .module)
            content.image = UIImage(systemName: "square.grid.2x2")
            mark(cell, selected: config.includedMeans.isEmpty)
        case .wheelchair:
            content.text = String(localized: "Wheelchair-accessible vehicles", bundle: .module)
            content.image = UIImage(systemName: "figure.roll")
            configureSwitch(cell, key: \.wheelchair)
        case .stairs:
            content.text = String(localized: "Avoid stairs", bundle: .module)
            content.image = UIImage(systemName: "stairs")
            configureSwitch(cell, key: \.noSolidStairs)
        case .reset:
            content.text = String(localized: "Reset options", bundle: .module)
            content.textProperties.alignment = .center
            content.textProperties.color = .systemBlue
            cell.accessibilityIdentifier = "transit.options.reset"
        case .time, .route, .changes, .speed: break
        }
        cell.contentConfiguration = content
    }

    private func mark(_ cell: UICollectionViewListCell, selected: Bool) {
        guard selected else { return }
        cell.accessories = [.checkmark()]
        cell.accessibilityTraits.insert(.selected)
    }

    private func configureSwitch(_ cell: UICollectionViewListCell, key: WritableKeyPath<TripRequest.Configuration, Bool>) {
        let control = UISwitch()
        control.isOn = draft.configuration[keyPath: key]
        control.isAccessibilityElement = false
        control.addAction(UIAction { [weak self, weak cell, weak control] _ in
            guard let control else { return }
            self?.draft.configuration[keyPath: key] = control.isOn
            cell?.accessibilityValue = control.accessibilityValue
        }, for: .valueChanged)
        cell.accessibilityTraits = [.button, .toggleButton]
        cell.accessibilityValue = control.accessibilityValue
        cell.accessories = [.customView(configuration: .init(customView: control, placement: .trailing()))]
    }

    private func configureChoice(_ cell: TripChoiceCell, for item: Item) {
        let config = draft.configuration
        let identifier = "transit.options.\(item)"
        switch item {
        case .route:
            cell.apply(title: String(localized: "Route", bundle: .module), value: config.routeType.localizedName,
                       identifier: identifier, menu: choice(RouteType.allCases, selection: \.routeType) { $0.localizedName })
        case .speed:
            cell.apply(title: String(localized: "Walking speed", bundle: .module), value: config.changeSpeed.localizedName,
                       identifier: identifier, menu: choice(ChangeSpeed.allCases, selection: \.changeSpeed) { $0.localizedName })
        case .changes:
            cell.apply(title: String(localized: "Transfers", bundle: .module), value: transferLimit(config.maxChanges),
                       identifier: identifier, menu: choice([9, 0, 1, 2], selection: \.maxChanges, name: transferLimit))
        default: break
        }
    }

    private func transferLimit(_ value: Int) -> String {
        switch value {
        case 9: String(localized: "Any", bundle: .module)
        case 0: String(localized: "Direct", bundle: .module)
        default: String(localized: "Up to \(value)", bundle: .module)
        }
    }

    private func choice<Value: Equatable>(
        _ values: [Value],
        selection: WritableKeyPath<TripRequest.Configuration, Value>,
        name: (Value) -> String
    ) -> UIMenu {
        let actions = values.map { value in
            let selected = draft.configuration[keyPath: selection] == value
            return UIAction(title: name(value), state: selected ? .on : .off) { [weak self] _ in
                self?.draft.configuration[keyPath: selection] = value
                self?.render(animated: false)
            }
        }
        return UIMenu(options: .singleSelection, children: actions)
    }

    override func collectionView(_ collectionView: UICollectionView, shouldHighlightItemAt indexPath: IndexPath) -> Bool {
        switch source.itemIdentifier(for: indexPath) {
        case .time, .speed, .route, .changes: false
        default: true
        }
    }

    override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let item = source.itemIdentifier(for: indexPath) else { return }
        switch item {
        case .modes: showsModes.toggle()
        case .allModes: draft.configuration.includedMeans = []
        case .mode(let group):
            draft.configuration.includedMeans.formSymmetricDifference(group.modes)
            if draft.configuration.includedMeans == Set(TransportType.allCases) { draft.configuration.includedMeans = [] }
        case .wheelchair: draft.configuration.wheelchair.toggle()
        case .stairs: draft.configuration.noSolidStairs.toggle()
        case .reset:
            draft.configuration = .init()
            if scope == .all { draft.date = nil }
            showsModes = false
        default: return
        }
        collectionView.deselectItem(at: indexPath, animated: true)
        render(animated: true, reset: item == .reset)
    }

    nonisolated deinit {}
}

#Preview("Trip options") {
    UINavigationController(rootViewController: TripOptionsViewController(options: .init()) { _ in })
}
