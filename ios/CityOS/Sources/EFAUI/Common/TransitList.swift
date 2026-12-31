import UIKit

enum TransitList {
    static func layout(
        appearance: UICollectionLayoutListConfiguration.Appearance = .plain,
        sectionGap: CGFloat? = nil,
        configure: @escaping (Int, inout UICollectionLayoutListConfiguration) -> Void = { _, _ in }
    ) -> UICollectionViewCompositionalLayout {
        UICollectionViewCompositionalLayout { index, environment in
            var list = UICollectionLayoutListConfiguration(appearance: appearance)
            configure(index, &list)
            let section = NSCollectionLayoutSection.list(using: list, layoutEnvironment: environment)
            section.contentInsetsReference = environment.traitCollection.horizontalSizeClass == .regular ? .readableContent : .safeArea
            if let sectionGap {
                section.contentInsets.bottom = sectionGap / 2
                if index > 0, list.headerMode == .none { section.contentInsets.top = sectionGap / 2 }
            }
            return section
        }
    }

    /// Keep a visible row at the same offset when a live departure is inserted or removed above it.
    static func apply<Section: Hashable & Sendable, Item: Hashable & Sendable>(
        _ newSnapshot: NSDiffableDataSourceSnapshot<Section, Item>,
        to source: UICollectionViewDiffableDataSource<Section, Item>,
        in collection: UICollectionView,
        reconfigure: (Item) -> Bool = { _ in true }
    ) {
        var snapshot = newSnapshot
        let existing = Set(source.snapshot().itemIdentifiers)
        snapshot.reconfigureItems(snapshot.itemIdentifiers.filter { existing.contains($0) && reconfigure($0) })
        let top = collection.contentOffset.y + collection.adjustedContentInset.top
        let anchor = top > 1 ? collection.indexPathsForVisibleItems.sorted().compactMap { path -> (Item, CGFloat)? in
            guard let item = source.itemIdentifier(for: path), snapshot.indexOfItem(item) != nil,
                  let frame = collection.layoutAttributesForItem(at: path)?.frame, frame.maxY > top + 1 else { return nil }
            return (item, frame.minY - collection.contentOffset.y)
        }.first : nil
        source.apply(snapshot, animatingDifferences: false) { [weak collection, weak source] in
            guard let collection, let source, let (item, offset) = anchor, let path = source.indexPath(for: item),
                  !collection.isDragging, !collection.isDecelerating,
                  let frame = collection.layoutAttributesForItem(at: path)?.frame else { return }
            let bottom = collection.contentSize.height + collection.adjustedContentInset.bottom - collection.bounds.height
            collection.contentOffset.y = max(-collection.adjustedContentInset.top, min(bottom, frame.minY - offset))
        }
    }

    static func headers(
        _ title: @escaping (Int) -> String?
    ) -> (UICollectionView, String, IndexPath) -> UICollectionReusableView? {
        let registration = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { header, _, indexPath in
            var content = UIListContentConfiguration.prominentInsetGroupedHeader()
            content.text = title(indexPath.section)
            content.textProperties.numberOfLines = 0
            header.contentConfiguration = content
            header.accessibilityTraits.insert(.header)
        }
        return { collection, _, indexPath in
            collection.dequeueConfiguredReusableSupplementary(using: registration, for: indexPath)
        }
    }

    static func disclosure(expanded: Bool) -> UICellAccessory {
        let config = UIImage.SymbolConfiguration(textStyle: .footnote, scale: .medium)
            .applying(UIImage.SymbolConfiguration(weight: .semibold))
        let image = UIImage(systemName: expanded ? "chevron.up" : "chevron.down", withConfiguration: config)
        let indicator = UIImageView(image: image)
        indicator.tintColor = .secondaryLabel
        indicator.isAccessibilityElement = false
        return .customView(configuration: .init(customView: indicator, placement: .trailing()))
    }

    static func unavailable(
        _ text: String,
        symbol: String,
        detail: String? = nil,
        retry: (() -> Void)? = nil
    ) -> UIContentUnavailableConfiguration {
        var state = UIContentUnavailableConfiguration.empty()
        state.text = text
        state.image = UIImage(systemName: symbol)
        state.secondaryText = detail
        if let retry {
            state.button.title = String(localized: "Try again", bundle: .module)
            state.buttonProperties.primaryAction = UIAction { _ in retry() }
        }
        return state
    }

    static func present(_ controller: UIViewController, from parent: UIViewController) {
        let navigation = UINavigationController(rootViewController: controller)
        navigation.modalPresentationStyle = .formSheet
        navigation.sheetPresentationController?.prefersGrabberVisible = true
        parent.present(navigation, animated: true)
    }
}
