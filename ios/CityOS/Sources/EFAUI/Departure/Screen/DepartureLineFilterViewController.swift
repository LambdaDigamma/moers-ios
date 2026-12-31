import EFAAPI
import UIKit

final class DepartureLineFilterViewController: UICollectionViewController, UISearchResultsUpdating {
    private nonisolated enum Item: Hashable { case all, line(String) }

    private let board: StopDepartureViewModel
    private let lines: [String]
    private var selected: Set<String>
    private var source: UICollectionViewDiffableDataSource<Int, Item>!
    private let onApply: (Set<String>) -> Void

    init(board: StopDepartureViewModel, onApply: @escaping (Set<String>) -> Void) {
        self.board = board
        self.lines = board.availableLines
        self.selected = board.lineFilter
        self.onApply = onApply
        super.init(collectionViewLayout: TransitList.layout())
        navigationItem.title = String(localized: "Filter lines", bundle: .module)
        if #available(iOS 26, *) { navigationItem.subtitle = board.stop.displayName }
        navigationItem.largeTitleDisplayMode = .never
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        collectionView.accessibilityIdentifier = "transit.lines"
        collectionView.backgroundColor = .systemBackground
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in
            self?.navigationController?.dismiss(animated: true)
        })
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in
            guard let self else { return }
            if selected != board.lineFilter { onApply(selected) }
            navigationController?.dismiss(animated: true)
        })
        navigationItem.rightBarButtonItem?.accessibilityIdentifier = "transit.lines.done"
        if lines.count > 12 { configureSearch() }
        configureList()
        showLines(matching: "")
    }

    private func configureSearch() {
        let search = UISearchController(searchResultsController: nil)
        search.obscuresBackgroundDuringPresentation = false
        search.hidesNavigationBarDuringPresentation = false
        search.automaticallyShowsCancelButton = false
        search.searchResultsUpdater = self
        search.searchBar.placeholder = String(localized: "Find a line", bundle: .module)
        search.searchBar.searchTextField.accessibilityIdentifier = "transit.lines.search"
        search.searchBar.autocorrectionType = .no
        navigationItem.searchController = search
        navigationItem.preferredSearchBarPlacement = .stacked
        navigationItem.hidesSearchBarWhenScrolling = false
        collectionView.keyboardDismissMode = .interactive
        definesPresentationContext = true
    }

    func updateSearchResults(for searchController: UISearchController) {
        showLines(matching: searchController.searchBar.text ?? "")
    }

    private func configureList() {
        let line = UICollectionView.CellRegistration<UICollectionViewListCell, Item> { [weak self] cell, _, item in
            guard let self else { return }
            var content = UIListContentConfiguration.cell()
            let active: Bool
            switch item {
            case .all:
                active = selected.isEmpty
                content.text = String(localized: "All lines", bundle: .module)
                content.textProperties.font = .preferredFont(forTextStyle: .headline)
                cell.accessibilityIdentifier = "transit.lines.all"
            case .line(let number):
                active = selected.contains(number)
                content.text = number
                cell.accessibilityIdentifier = "transit.lines.\(number)"
            }
            cell.contentConfiguration = content
            cell.accessories = active ? [.checkmark()] : []
            cell.accessibilityTraits = active ? [.button, .selected] : .button
        }
        source = UICollectionViewDiffableDataSource(collectionView: collectionView) { collection, indexPath, item in
            collection.dequeueConfiguredReusableCell(using: line, for: indexPath, item: item)
        }
    }

    private func showLines(matching text: String) {
        let query = text.filter { !$0.isWhitespace }
        let matches = query.isEmpty ? lines : lines.filter { line in
            line.filter { !$0.isWhitespace }.localizedStandardContains(query)
        }
        var snapshot = NSDiffableDataSourceSnapshot<Int, Item>()
        snapshot.appendSections([0])
        if query.isEmpty { snapshot.appendItems([.all]) }
        snapshot.appendItems(matches.map(Item.line))
        source.apply(snapshot, animatingDifferences: false)
        contentUnavailableConfiguration = snapshot.numberOfItems == 0 ? UIContentUnavailableConfiguration.search() : nil
    }

    override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard let item = source.itemIdentifier(for: indexPath) else { return }
        navigationItem.searchController?.searchBar.resignFirstResponder()
        switch item {
        case .all: selected = []
        case .line(let value):
            if !selected.insert(value).inserted { selected.remove(value) }
        }
        UISelectionFeedbackGenerator().selectionChanged()
        var snapshot = source.snapshot()
        snapshot.reconfigureItems(snapshot.itemIdentifiers)
        source.apply(snapshot, animatingDifferences: false)
    }

    static func show(for board: StopDepartureViewModel, in parent: UIViewController, onApply: @escaping (Set<String>) -> Void) {
        let picker = DepartureLineFilterViewController(board: board, onApply: onApply)
        let navigation = UINavigationController(rootViewController: picker)
        navigation.modalPresentationStyle = .formSheet
        navigation.sheetPresentationController?.detents = picker.lines.count > 12 ? [.large()] : [.medium(), .large()]
        navigation.sheetPresentationController?.prefersGrabberVisible = true
        parent.present(navigation, animated: true)
    }

    nonisolated deinit {}
}

#Preview("Line filter") {
    let board = StopDepartureViewModel(service: StaticTransitService(), lineFilter: ["RB31", "929"])
    return UINavigationController(rootViewController: DepartureLineFilterViewController(board: board) { _ in })
}
