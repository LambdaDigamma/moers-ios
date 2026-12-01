//
//  NewsFeedViewController.swift
//  moers festival
//

import UIKit
import SafariServices
import FactoryKit

/// A cell that can be the source of a zoom transition to its item.
protocol NewsThumbnailCell: UICollectionViewCell {
    var thumbnailView: UIView { get }
}

extension NewsCardCell: NewsThumbnailCell {}
extension NewsRowCell: NewsThumbnailCell {}
extension NewsTileCell: NewsThumbnailCell {}

/// The news tab: sections of stories, clips and pictures in one collection view.
final class NewsFeedViewController: UIViewController, UICollectionViewDelegate {

    /// A section as the collection view knows it: everything its layout and header show. The
    /// layout reads only this, so it can still describe the sections an update is replacing; and
    /// a section that changes how it looks is a new section with new cells.
    nonisolated struct Section: Hashable, Sendable {
        let id: NewsSection.ID
        let layout: NewsSection.Layout
        let title: String?
        let link: ContentLink?

        init(_ section: NewsSection) {
            id = section.id
            layout = section.layout
            title = section.title
            link = section.link
        }
    }

    /// An item at its place in a section. The same item can be shown in two sections.
    nonisolated struct Row: Hashable, Sendable {
        let section: Section
        let item: NewsItem.ID
    }

    private let service: any NewsService
    private let cache: NewsFeedCache
    private let onSelect: (NewsItem) -> Void

    private var items: [Row: NewsItem] = [:]
    private var isLoading = false
    private var loadError: (any Error)?
    private var loadTask: Task<Void, Never>?

    private let playback = NewsVideoPlayback()
    private var focusedClip: Row?
    private var focusCandidate: IndexPath?
    private var selectedRow: Row?

    private lazy var collectionView = UICollectionView(frame: .zero, collectionViewLayout: makeLayout())
    private lazy var dataSource = makeDataSource()

    convenience init(onSelect: @escaping (NewsItem) -> Void) {
        self.init(
            service: Container.shared.newsService(),
            cache: Container.shared.newsFeedCache(),
            onSelect: onSelect
        )
    }

    init(service: any NewsService, cache: NewsFeedCache, onSelect: @escaping (NewsItem) -> Void) {
        self.service = service
        self.cache = cache
        self.onSelect = onSelect
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    nonisolated deinit {
        loadTask?.cancel()
    }

    /// The picture of the item that was opened last, while its cell is on screen.
    var selectedThumbnailView: UIView? {
        guard let selectedRow, let indexPath = dataSource.indexPath(for: selectedRow) else { return nil }
        return (collectionView.cellForItem(at: indexPath) as? any NewsThumbnailCell)?.thumbnailView
    }

    // MARK: - UIViewController Lifecycle

    override func loadView() {
        view = collectionView
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        collectionView.delegate = self
        collectionView.accessibilityIdentifier = "NewsFeed"
        if #available(iOS 26.0, *) {
            collectionView.topEdgeEffect.style = .soft
        }
        collectionView.refreshControl = UIRefreshControl(frame: .zero, primaryAction: UIAction { [weak self] _ in
            self?.load(revalidating: true)
        })
        _ = dataSource

        // Card heights and title fonts follow the text size.
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (self: Self, _) in
            var snapshot = self.dataSource.snapshot()
            snapshot.reconfigureItems(snapshot.itemIdentifiers)
            self.dataSource.apply(snapshot, animatingDifferences: false)
            self.collectionView.collectionViewLayout.invalidateLayout()
        }

        NotificationCenter.default.addObserver(
            self, selector: #selector(playFocusedClip), name: UIScene.didActivateNotification, object: nil
        )

        load(revalidating: false)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        playFocusedClip()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        playback.stop()
    }

    // MARK: - Loading

    private func load(revalidating: Bool) {
        loadTask?.cancel()
        isLoading = true
        setNeedsUpdateContentUnavailableConfiguration()

        loadTask = Task { [weak self, service, cache] in
            // The copy from the last launch shows at once and stays when there is no connection.
            if self?.items.isEmpty == true, let cached = await cache.load() {
                self?.show(cached, animated: false)
            }
            do {
                let feed = try await service.feed(revalidating: revalidating)
                guard !Task.isCancelled, let self else { return }
                loadError = nil
                show(feed, animated: !items.isEmpty)
                await cache.save(feed)
            } catch {
                guard !Task.isCancelled else { return }
                self?.loadError = error
            }
            guard let self else { return }
            isLoading = false
            collectionView.refreshControl?.endRefreshing()
            setNeedsUpdateContentUnavailableConfiguration()
        }
    }

    override func updateContentUnavailableConfiguration(using state: UIContentUnavailableConfigurationState) {
        if !items.isEmpty {
            contentUnavailableConfiguration = nil
        } else if isLoading {
            contentUnavailableConfiguration = UIContentUnavailableConfiguration.loading()
        } else {
            var configuration = UIContentUnavailableConfiguration.empty()
            if loadError != nil {
                configuration.image = UIImage(systemName: "wifi.exclamationmark")
                configuration.text = String(localized: "News could not be loaded")
                configuration.secondaryText = String(localized: "Check your connection and try again.")
                configuration.button.title = String(localized: "Try Again")
                configuration.buttonProperties.primaryAction = UIAction { [weak self] _ in self?.load(revalidating: true) }
            } else {
                configuration.image = UIImage(systemName: "newspaper")
                configuration.text = String(localized: "No news yet")
            }
            contentUnavailableConfiguration = configuration
        }
    }

    // MARK: - Data source

    private func show(_ feed: NewsFeed, animated: Bool) {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Row>()
        var items: [Row: NewsItem] = [:]
        var shownSections: Set<NewsSection.ID> = []

        for section in feed.sections where !section.items.isEmpty && shownSections.insert(section.id).inserted {
            let identifier = Section(section)
            // An item listed twice in a section is shown once.
            let rows = section.items.compactMap { item in
                let row = Row(section: identifier, item: item.id)
                return items.updateValue(item, forKey: row) == nil ? row : nil
            }
            snapshot.appendSections([identifier])
            snapshot.appendItems(rows, toSection: identifier)
        }

        snapshot.reconfigureItems(snapshot.itemIdentifiers.filter { row in
            guard let old = self.items[row] else { return false }
            return old != items[row]
        })

        self.items = items
        focusCandidate = nil
        dataSource.apply(snapshot, animatingDifferences: animated)
        setNeedsUpdateContentUnavailableConfiguration()
    }

    private func makeDataSource() -> UICollectionViewDiffableDataSource<Section, Row> {
        let card = UICollectionView.CellRegistration<NewsCardCell, Row> { [weak self] cell, _, row in
            guard let item = self?.items[row] else { return }
            cell.configure(with: item, style: row.section.layout == .videos ? .clip : .story)
        }
        let listRow = UICollectionView.CellRegistration<NewsRowCell, Row> { [weak self] cell, _, row in
            guard let item = self?.items[row] else { return }
            cell.configure(with: item)
        }
        let tile = UICollectionView.CellRegistration<NewsTileCell, Row> { [weak self] cell, _, row in
            guard let item = self?.items[row] else { return }
            cell.configure(with: item)
        }
        let header = UICollectionView.SupplementaryRegistration<NewsSectionHeaderView>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { [weak self] view, _, indexPath in
            guard let self, let section = dataSource.sectionIdentifier(for: indexPath.section) else { return }
            view.configure(title: section.title, link: section.link) { [weak self] url in
                self?.openNewsLink(url)
            }
        }

        let dataSource = UICollectionViewDiffableDataSource<Section, Row>(
            collectionView: collectionView
        ) { collectionView, indexPath, row in
            switch row.section.layout {
            case .hero, .videos:
                collectionView.dequeueConfiguredReusableCell(using: card, for: indexPath, item: row)
            case .grid:
                collectionView.dequeueConfiguredReusableCell(using: tile, for: indexPath, item: row)
            case .list:
                collectionView.dequeueConfiguredReusableCell(using: listRow, for: indexPath, item: row)
            }
        }
        dataSource.supplementaryViewProvider = { (collectionView: UICollectionView, _: String, indexPath: IndexPath) in
            collectionView.dequeueConfiguredReusableSupplementary(using: header, for: indexPath)
        }
        return dataSource
    }

    // MARK: - Layout

    private func makeLayout() -> UICollectionViewLayout {
        let configuration = UICollectionViewCompositionalLayoutConfiguration()
        configuration.interSectionSpacing = NewsFeedLayout.sectionSpacing

        return UICollectionViewCompositionalLayout(sectionProvider: { [weak self] index, environment in
            guard let self, let section = dataSource.sectionIdentifier(for: index) else { return nil }

            let layoutSection = NewsFeedLayout.section(
                for: section.layout,
                itemCount: dataSource.snapshot().numberOfItems(inSection: section),
                hasHeader: section.title != nil,
                environment: environment
            )
            if section.layout == .videos {
                layoutSection.visibleItemsInvalidationHandler = { [weak self] visibleItems, offset, _ in
                    self?.updateFocusedClip(among: visibleItems, offset: offset)
                }
            }
            return layoutSection
        }, configuration: configuration)
    }

    // MARK: - Clips

    /// The first clip that is fully inside its row plays, while most of the row is on screen.
    /// This runs on every frame of a scroll, so it only compares frames.
    private func updateFocusedClip(among visibleItems: [any NSCollectionLayoutVisibleItem], offset: CGPoint) {
        let visibleBounds = collectionView.bounds.inset(by: collectionView.adjustedContentInset)
        let candidate = visibleItems
            .filter { item in
                item.representedElementCategory == .cell
                    && item.frame.minX >= offset.x - 1
                    && visibleBounds.minY < item.frame.midY && item.frame.midY < visibleBounds.maxY
            }
            .min { $0.frame.minX < $1.frame.minX }?
            .indexPath

        guard candidate != focusCandidate else { return }
        focusCandidate = candidate
        focusedClip = candidate.flatMap { dataSource.itemIdentifier(for: $0) }
        playFocusedClip()
    }

    @objc private func playFocusedClip() {
        guard let focusedClip, viewIfLoaded?.window != nil,
              let indexPath = dataSource.indexPath(for: focusedClip),
              let cell = collectionView.cellForItem(at: indexPath) as? NewsCardCell else {
            playback.stop()
            return
        }
        playback.focus(items[focusedClip]?.video, in: cell.playerView)
    }

    func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        // The clip in focus can get its cell after the focus was set.
        if let focusedClip, dataSource.itemIdentifier(for: indexPath) == focusedClip {
            playFocusedClip()
        }
    }

    func collectionView(_ collectionView: UICollectionView, didEndDisplaying cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        // The row of clips left the screen; nothing reports that through the layout.
        if (cell as? NewsCardCell)?.playerView.player != nil {
            focusCandidate = nil
            focusedClip = nil
            playback.stop()
        }
    }

    // MARK: - Selection and menus

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard let row = dataSource.itemIdentifier(for: indexPath), let item = items[row] else { return }
        selectedRow = row
        onSelect(item)
    }

    func collectionView(
        _ collectionView: UICollectionView,
        contextMenuConfigurationForItemsAt indexPaths: [IndexPath],
        point: CGPoint
    ) -> UIContextMenuConfiguration? {
        guard let indexPath = indexPaths.first,
              let row = dataSource.itemIdentifier(for: indexPath),
              let item = items[row], let url = item.url else { return nil }

        return UIContextMenuConfiguration(actionProvider: { [weak self] _ in
            UIMenu(children: [
                UIAction(title: item.openLinkTitle, image: UIImage(systemName: "arrow.up.right")) { _ in
                    self?.openNewsLink(url)
                },
                UIAction(title: String(localized: "Share"), image: UIImage(systemName: "square.and.arrow.up")) { _ in
                    guard let self else { return }
                    let sheet = UIActivityViewController(activityItems: [url], applicationActivities: nil)
                    sheet.popoverPresentationController?.sourceView = self.dataSource.indexPath(for: row).flatMap { collectionView.cellForItem(at: $0) } ?? self.view
                    self.present(sheet, animated: true)
                }
            ])
        })
    }

}

nonisolated extension NewsItem {

    /// The title of the action that opens the item where it was published.
    var openLinkTitle: String {
        kind == .instagram ? String(localized: "Open in Instagram") : String(localized: "Open in Browser")
    }

}

extension UIViewController {

    /// Opens a link from the news: in the app that owns it when there is one, in a browser sheet otherwise.
    func openNewsLink(_ url: URL) {
        UIApplication.shared.open(url, options: [.universalLinksOnly: true]) { [weak self] opened in
            guard !opened else { return }
            if ["http", "https"].contains(url.scheme?.lowercased()) {
                self?.present(SFSafariViewController(url: url), animated: true)
            } else {
                UIApplication.shared.open(url)
            }
        }
    }

}
