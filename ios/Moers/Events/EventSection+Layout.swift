import UIKit

@MainActor
extension EventSection {
    func layout(in environment: NSCollectionLayoutEnvironment) -> NSCollectionLayoutSection {
        switch self {
        case .loading, .empty:
            Self.cardSectionLayout(height: 220)
        case .quickFilters:
            Self.quickFilterSectionLayout(environment: environment)
        case .spotlights:
            Self.spotlightSectionLayout(environment: environment)
        case .today, .tomorrow, .nextDays, .month, .undated:
            Self.listSectionLayout(environment: environment)
        }
    }

    private static func quickFilterSectionLayout(environment: NSCollectionLayoutEnvironment) -> NSCollectionLayoutSection {
        let usesVerticalRows = environment.traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        let itemSize = NSCollectionLayoutSize(
            widthDimension: usesVerticalRows ? .fractionalWidth(1) : .estimated(104),
            heightDimension: .estimated(44)
        )
        let item = NSCollectionLayoutItem(layoutSize: itemSize)
        let group = NSCollectionLayoutGroup.horizontal(layoutSize: itemSize, subitems: [item])
        let section = NSCollectionLayoutSection(group: group)
        section.orthogonalScrollingBehavior = usesVerticalRows ? .none : .continuous
        section.interGroupSpacing = 8
        section.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 20, bottom: 22, trailing: 20)

        return section
    }

    private static func spotlightSectionLayout(environment: NSCollectionLayoutEnvironment) -> NSCollectionLayoutSection {
        let vertical = environment.traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        let available = max(1, environment.container.effectiveContentSize.width - 40)
        let columns = max(1, floor(available / 360))
        let width = min(440, (available - 28 - (columns - 1) * 14) / columns)
        let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(290))
        let groupSize = NSCollectionLayoutSize(
            widthDimension: vertical ? .fractionalWidth(1) : .absolute(max(1, width)),
            heightDimension: size.heightDimension
        )
        let item = NSCollectionLayoutItem(layoutSize: size)
        let group = NSCollectionLayoutGroup.horizontal(layoutSize: groupSize, subitems: [item])
        let section = NSCollectionLayoutSection(group: group)
        section.orthogonalScrollingBehavior = vertical ? .none : .continuousGroupLeadingBoundary
        section.interGroupSpacing = 14
        section.contentInsets = .init(top: 0, leading: 20, bottom: 26, trailing: 20)
        section.boundarySupplementaryItems = [sectionHeader()]
        return section
    }

    private static func listSectionLayout(environment: NSCollectionLayoutEnvironment) -> NSCollectionLayoutSection {
        let wide = environment.container.effectiveContentSize.width >= 760
            && !environment.traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        let item = NSCollectionLayoutItem(layoutSize: .init(
            widthDimension: .fractionalWidth(wide ? 0.5 : 1),
            heightDimension: wide ? .uniformAcrossSiblings(estimate: 98) : .estimated(98)
        ))
        let group = NSCollectionLayoutGroup.horizontal(
            layoutSize: .init(widthDimension: .fractionalWidth(1), heightDimension: .estimated(98)),
            repeatingSubitem: item, count: wide ? 2 : 1
        )
        group.interItemSpacing = .fixed(24)
        let section = NSCollectionLayoutSection(group: group)
        section.interGroupSpacing = 6
        section.contentInsets = .init(top: 0, leading: 20, bottom: 20, trailing: 20)
        section.boundarySupplementaryItems = [sectionHeader()]
        return section
    }

    private static func cardSectionLayout(height: CGFloat) -> NSCollectionLayoutSection {
        let itemSize = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1),
            heightDimension: .estimated(height)
        )
        let item = NSCollectionLayoutItem(layoutSize: itemSize)
        let group = NSCollectionLayoutGroup.vertical(layoutSize: itemSize, subitems: [item])
        let section = NSCollectionLayoutSection(group: group)
        section.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 20, bottom: 20, trailing: 20)

        return section
    }

    private static func sectionHeader() -> NSCollectionLayoutBoundarySupplementaryItem {
        NSCollectionLayoutBoundarySupplementaryItem(
            layoutSize: NSCollectionLayoutSize(
                widthDimension: .fractionalWidth(1),
                heightDimension: .estimated(44)
            ),
            elementKind: UICollectionView.elementKindSectionHeader,
            alignment: .top
        )
    }
}
