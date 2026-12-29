//
//  OtherViewController.swift
//  Moers
//
//  Created by Lennart Fischer on 19.05.18.
//  Copyright © 2018 Lennart Fischer. All rights reserved.
//

import AppScaffold
import Core
import UIKit

public final class OtherViewController: UICollectionViewController {

    public weak var coordinator: OtherCoordinator?

    private var menu: UICollectionViewDiffableDataSource<OtherMenuSection, OtherMenuItem>!

    public init() {
        let layout = UICollectionViewCompositionalLayout { index, environment in
            let section = OtherMenuSection.allCases[index]
            var configuration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
            configuration.headerMode = section.title == nil ? .none : .supplementary
            // Match the title after the Settings row's icon and spacing.
            configuration.separatorConfiguration.bottomSeparatorInsets.leading = 58
            configuration.footerMode = section == .legal ? .supplementary : .none
            let group = NSCollectionLayoutSection.list(using: configuration, layoutEnvironment: environment)
            group.contentInsetsReference = .readableContent
            return group
        }
        super.init(collectionViewLayout: layout)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        title = AppStrings.Menu.other
        collectionView.accessibilityIdentifier = "other.list"
        collectionView.backgroundColor = .systemGroupedBackground
        if #available(iOS 26, *) {
            collectionView.topEdgeEffect.style = .soft
        }
        configureMenu()
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        AnalyticsManager.shared.logOpenedOther()
        UserActivity.current = UserActivities.configureOther()
    }

    private func configureMenu() {
        let row = UICollectionView.CellRegistration<UICollectionViewListCell, OtherMenuItem> { cell, _, item in
            var content = item.content
            content.titleNumberOfLines = 0
            cell.contentConfiguration = content
            cell.accessories = [.disclosureIndicator()]
            cell.accessibilityIdentifier = "other.\(item.rawValue)"
            cell.isAccessibilityElement = true
            cell.accessibilityLabel = content.title
            cell.contentView.accessibilityElementsHidden = true
            cell.accessibilityTraits.insert(.button)
        }
        let header = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { header, _, indexPath in
            var content = UIListContentConfiguration.groupedHeader()
            content.text = OtherMenuSection.allCases[indexPath.section].title
            header.contentConfiguration = content
            header.accessibilityTraits.insert(.header)
        }
        let footer = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionFooter
        ) { footer, _, _ in
            var content = UIListContentConfiguration.groupedFooter()
            content.text = Bundle.main.versionString
            footer.contentConfiguration = content
        }
        menu = UICollectionViewDiffableDataSource(collectionView: collectionView) { collection, indexPath, item in
            collection.dequeueConfiguredReusableCell(using: row, for: indexPath, item: item)
        }
        menu.supplementaryViewProvider = { collection, kind, indexPath in
            collection.dequeueConfiguredReusableSupplementary(
                using: kind == UICollectionView.elementKindSectionHeader ? header : footer,
                for: indexPath
            )
        }

        var snapshot = NSDiffableDataSourceSnapshot<OtherMenuSection, OtherMenuItem>()
        for section in OtherMenuSection.allCases {
            snapshot.appendSections([section])
            snapshot.appendItems(section.items, toSection: section)
        }
        menu.apply(snapshot, animatingDifferences: false)
    }

    public override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let coordinator, let item = menu.itemIdentifier(for: indexPath) else { return }
        collectionView.deselectItem(at: indexPath, animated: true)
        item.action(coordinator)
    }

    nonisolated deinit {}
}

#Preview("Other") {
    let navigation = UINavigationController(rootViewController: OtherViewController())
    navigation.navigationBar.prefersLargeTitles = true
    return navigation
}
