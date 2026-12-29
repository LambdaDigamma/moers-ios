import UIKit

public final class SearchDrawerView: UIView {

    let collectionView: UICollectionView

    init() {
        let layout = UICollectionViewCompositionalLayout { index, environment in
            if index == MapSearchSection.categories.rawValue {
                return Self.categoriesLayout(in: environment)
            }

            var configuration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
            configuration.headerMode = .supplementary
            configuration.backgroundColor = .clear
            return NSCollectionLayoutSection.list(using: configuration, layoutEnvironment: environment)
        }
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        super.init(frame: .zero)

        collectionView.backgroundColor = .clear
        collectionView.keyboardDismissMode = .interactive
        collectionView.accessibilityIdentifier = "MapPlaces"
        keyboardLayoutGuide.usesBottomSafeArea = false
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(collectionView)

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: keyboardLayoutGuide.topAnchor)
        ])
    }

    private static func categoriesLayout(in environment: NSCollectionLayoutEnvironment) -> NSCollectionLayoutSection {
        let vertical = environment.traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        let size = NSCollectionLayoutSize(
            widthDimension: vertical ? .fractionalWidth(1) : .estimated(120),
            heightDimension: .estimated(44)
        )
        let item = NSCollectionLayoutItem(layoutSize: size)
        let group = NSCollectionLayoutGroup.horizontal(layoutSize: size, subitems: [item])
        let section = NSCollectionLayoutSection(group: group)
        section.orthogonalScrollingBehavior = vertical ? .none : .continuous
        section.interGroupSpacing = 10
        section.contentInsets = .init(top: 4, leading: 16, bottom: 4, trailing: 16)
        return section
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    nonisolated deinit {}
}
