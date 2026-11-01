//
//  OtherView.swift
//  moers festival
//
//  Created by Lennart Fischer on 15.04.19.
//  Copyright © 2019 CodeForNiederrhein. All rights reserved.
//

import UIKit

class OtherView: UIView {
    
    // MARK: - Properties
    
    private let viewModel: OtherViewModel
    private let dataSource: OtherDataSource
    private static let listBackgroundColor = UIColor { traits in
        let color: UIColor = traits.userInterfaceStyle == .dark ? .systemBackground : .systemGroupedBackground
        return color.resolvedColor(with: traits)
    }
    
    public init(viewModel: OtherViewModel) {
        self.viewModel = viewModel
        self.dataSource = OtherDataSource(viewModel: viewModel)
        super.init(frame: .zero)
        self.setupUI()
        self.setupConstraints()
        self.setupTheming()
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - UI
    
    lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewCompositionalLayout { sectionIndex, layoutEnvironment in
            var configuration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
            configuration.backgroundColor = Self.listBackgroundColor
            configuration.headerMode = sectionIndex == 0 ? .none : .supplementary
            configuration.showsSeparators = sectionIndex != 0

            let section = NSCollectionLayoutSection.list(
                using: configuration,
                layoutEnvironment: layoutEnvironment
            )
            section.contentInsetsReference = .readableContent
            return section
        }
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = Self.listBackgroundColor
        collectionView.accessibilityIdentifier = "InfoCollectionView"
        return collectionView
    }()
    
    private func setupUI() {
        self.addSubview(collectionView)
        dataSource.setupDataSource(collectionView: collectionView)
        
    }
    
    private func setupConstraints() {
        
        let constraints = [
            collectionView.topAnchor.constraint(equalTo: self.topAnchor, constant: 0),
            collectionView.leadingAnchor.constraint(equalTo: self.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: self.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: self.bottomAnchor)
        ]
        
        NSLayoutConstraint.activate(constraints)
        
    }
    
    private func setupTheming() {
        
        self.backgroundColor = Self.listBackgroundColor
        self.collectionView.backgroundColor = Self.listBackgroundColor
        
        if #available(iOS 26.0, *) {
            self.collectionView.topEdgeEffect.style = .soft
        }
        
    }
    
    public func setCollectionViewDelegate(_ delegate: UICollectionViewDelegate) {
        self.collectionView.delegate = delegate
    }
    
    public func update() {
        dataSource.update()
    }

    public func rowAction(for indexPath: IndexPath) -> (() -> Void)? {
        dataSource.itemIdentifier(for: indexPath)?.action
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}

#if DEBUG
#Preview("Festival information, narrow", traits: .fixedLayout(width: 390, height: 844)) {
    OtherView(viewModel: OtherViewModel(
        hero: OtherHeroContent(
            title: "Info for your festival visit",
            subtitle: "Tickets, travel and access information.",
            symbolName: "info.circle.fill",
            iconStyle: .indigo
        ),
        sections: [Section(title: "Information", rows: [
            Row(title: "Tickets", symbolName: "ticket.fill", iconStyle: .orange),
            Row(title: "Licenses", symbolName: "curlybraces.square.fill", iconStyle: .gray)
        ])]
    ))
}
#endif
