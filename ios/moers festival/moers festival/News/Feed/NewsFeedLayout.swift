//
//  NewsFeedLayout.swift
//  moers festival
//

import UIKit

/// The layout of a page: one kind of layout section per kind of news section, and a row as
/// tall as its content for a text or a banner.
enum NewsFeedLayout {

    static let sectionSpacing: CGFloat = 32

    static func section(
        for layout: NewsSection.Layout,
        itemCount: Int,
        hasHeader: Bool,
        environment: NSCollectionLayoutEnvironment
    ) -> NSCollectionLayoutSection {
        let margin = margin(in: environment)
        let contentWidth = environment.container.effectiveContentSize.width - 2 * margin

        let section: NSCollectionLayoutSection
        switch layout {
        case .hero:
            // The next card shows at the trailing edge, so the row reads as one that pages.
            let cardWidth = itemCount > 1 ? min(contentWidth - 28, 380) : min(contentWidth, 520)
            section = cards(width: cardWidth, style: .story, traits: environment.traitCollection)
            section.orthogonalScrollingBehavior = .groupPaging
        case .videos:
            section = cards(width: 180, style: .clip, traits: environment.traitCollection)
            section.orthogonalScrollingBehavior = .continuousGroupLeadingBoundary
        case .list:
            section = rows(columns: contentWidth >= 700 ? 2 : 1)
        case .grid:
            section = tiles(columns: max(3, Int(contentWidth / 150)), contentWidth: contentWidth)
        }

        return finish(section, margin: margin, hasHeader: hasHeader)
    }

    /// The one row of a text or a banner block.
    static func block(hasHeader: Bool, environment: NSCollectionLayoutEnvironment) -> NSCollectionLayoutSection {
        let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(200))
        let group = NSCollectionLayoutGroup.vertical(layoutSize: size, subitems: [NSCollectionLayoutItem(layoutSize: size)])
        return finish(NSCollectionLayoutSection(group: group), margin: margin(in: environment), hasHeader: hasHeader)
    }

    /// Content keeps to a column in a wide window; rows that scroll sideways still reach the edges.
    private static func margin(in environment: NSCollectionLayoutEnvironment) -> CGFloat {
        max(20, (environment.container.effectiveContentSize.width - 1_000) / 2)
    }

    private static func finish(_ section: NSCollectionLayoutSection, margin: CGFloat, hasHeader: Bool) -> NSCollectionLayoutSection {
        section.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: margin, bottom: 0, trailing: margin)

        if hasHeader {
            section.boundarySupplementaryItems = [
                NSCollectionLayoutBoundarySupplementaryItem(
                    layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(40)),
                    elementKind: UICollectionView.elementKindSectionHeader,
                    alignment: .top
                )
            ]
        }

        return section
    }

    private static func cards(width: CGFloat, style: NewsCardCell.Style, traits: UITraitCollection) -> NSCollectionLayoutSection {
        let height = (width * style.mediaAspect).rounded() + NewsCardCell.textHeight(style: style, compatibleWith: traits).rounded(.up)
        let item = NSCollectionLayoutItem(
            layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .fractionalHeight(1))
        )
        let group = NSCollectionLayoutGroup.horizontal(
            layoutSize: NSCollectionLayoutSize(widthDimension: .absolute(width), heightDimension: .absolute(height)),
            subitems: [item]
        )
        let section = NSCollectionLayoutSection(group: group)
        section.interGroupSpacing = 12
        return section
    }

    private static func rows(columns: Int) -> NSCollectionLayoutSection {
        // Rows side by side share the height of the taller one, so their separators line up.
        let height: NSCollectionLayoutDimension = columns > 1 ? .uniformAcrossSiblings(estimate: 134) : .estimated(134)
        let item = NSCollectionLayoutItem(
            layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1 / CGFloat(columns)), heightDimension: height)
        )
        let group = NSCollectionLayoutGroup.horizontal(
            layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(134)),
            repeatingSubitem: item,
            count: columns
        )
        group.interItemSpacing = .fixed(32)
        return NSCollectionLayoutSection(group: group)
    }

    private static func tiles(columns: Int, contentWidth: CGFloat) -> NSCollectionLayoutSection {
        let spacing: CGFloat = 4
        let tileWidth = (contentWidth - spacing * CGFloat(columns - 1)) / CGFloat(columns)
        let item = NSCollectionLayoutItem(
            layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1 / CGFloat(columns)), heightDimension: .fractionalHeight(1))
        )
        let group = NSCollectionLayoutGroup.horizontal(
            layoutSize: NSCollectionLayoutSize(
                widthDimension: .fractionalWidth(1),
                heightDimension: .absolute((tileWidth * NewsCardCell.Style.story.mediaAspect).rounded())
            ),
            repeatingSubitem: item,
            count: columns
        )
        group.interItemSpacing = .fixed(spacing)
        let section = NSCollectionLayoutSection(group: group)
        section.interGroupSpacing = spacing
        return section
    }

}
