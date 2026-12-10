//
//  NewsFeedViewController.swift
//  moers festival
//

import UIKit
import SafariServices
import FactoryKit

/// A cell that can be the source of a zoom transition to its item.
protocol NewsThumbnailCell: UICollectionViewCell {
    var thumbnailView: NewsImageView { get }
}

extension NewsCardCell: NewsThumbnailCell {}
extension NewsRowCell: NewsThumbnailCell {}
extension NewsTileCell: NewsThumbnailCell {}
extension NewsBannerCell: NewsThumbnailCell {}

/// A page of the news tab: text, banners and sections of stories, clips and pictures in one
/// collection view, one collection view section per block.
final class NewsFeedViewController: UIViewController, UICollectionViewDelegate {

    /// A block as the collection view knows it: everything its layout and header show. The
    /// layout reads only this, so it can still describe the blocks an update is replacing; and
    /// a block that changes how it looks is a new section with new cells.
    nonisolated struct Section: Hashable, Sendable {

        enum Style: Hashable, Sendable {
            case items(NewsSection.Layout)
            case text
            case banner
        }

        let id: NewsPageBlock.ID
        let style: Style
        let title: String?
        let link: ContentLink?

        init(_ block: NewsPageBlock) {
            id = block.id
            switch block {
            case .section(let section):
                style = .items(section.layout)
                title = section.title
                link = section.link
            case .text(let text):
                style = .text
                title = text.heading?.isEmpty == false ? text.heading : nil
                link = nil
            case .banner:
                style = .banner
                title = nil
                link = nil
            }
        }
    }

    nonisolated enum Row: Hashable, Sendable {
        /// An item at its place in a section. The same item can be shown in two sections.
        case item(Section, NewsItem.ID)
        /// The one row of a text or a banner.
        case block(Section)

        var section: Section {
            switch self {
            case .item(let section, _), .block(let section): section
            }
        }
    }

    private let source: NewsPageSource
    private let service: any NewsService
    private let cache: NewsFeedCache?
    private let onOpen: (NewsPageTarget) -> Void

    private var items: [Row: NewsItem] = [:]
    private var blocks: [NewsPageBlock.ID: NewsPageBlock] = [:]
    /// Built text by block, for the current text size.
    private var texts: [NewsPageBlock.ID: NSAttributedString] = [:]
    private var isLoading = false
    private var loadError: (any Error)?
    private var loadTask: Task<Void, Never>?

    private let playback = NewsVideoPlayback()
    private var focusedClip: Row?
    private var focusCandidate: IndexPath?
    private var selectedRow: Row?

    private lazy var collectionView = UICollectionView(frame: .zero, collectionViewLayout: makeLayout())
    private lazy var dataSource = makeDataSource()

    /// The news tab keeps its page for the next launch; a page a banner leads to is loaded each time.
    convenience init(source: NewsPageSource = .newsScreen, onOpen: @escaping (NewsPageTarget) -> Void) {
        self.init(
            source: source,
            service: Container.shared.newsService(),
            cache: source == .newsScreen ? Container.shared.newsFeedCache() : nil,
            onOpen: onOpen
        )
    }

    init(
        source: NewsPageSource = .newsScreen,
        service: any NewsService,
        cache: NewsFeedCache?,
        onOpen: @escaping (NewsPageTarget) -> Void
    ) {
        self.source = source
        self.service = service
        self.cache = cache
        self.onOpen = onOpen
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    nonisolated deinit {
        loadTask?.cancel()
    }

    /// The picture of the item that was opened last, while its cell is on screen.
    var selectedThumbnailView: NewsImageView? {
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

        // Card heights, title fonts and text follow the text size.
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (self: Self, _) in
            self.texts.removeAll()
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

        loadTask = Task { [weak self, service, cache, source] in
            // The copy from the last launch shows at once and stays when there is no connection.
            if self?.hasContent == false, let cached = await cache?.load() {
                self?.show(cached, animated: false)
            }
            do {
                let page = try await service.page(source, revalidating: revalidating)
                guard !Task.isCancelled, let self else { return }
                loadError = nil
                show(page, animated: hasContent)
                await cache?.save(page)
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

    private var hasContent: Bool {
        dataSource.snapshot().numberOfItems > 0
    }

    override func updateContentUnavailableConfiguration(using state: UIContentUnavailableConfigurationState) {
        if hasContent {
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
            } else if source == .newsScreen {
                configuration.image = UIImage(systemName: "newspaper")
                configuration.text = String(localized: "No news yet")
            } else {
                configuration.image = UIImage(systemName: "doc.text")
                configuration.text = String(localized: "This page is not available")
            }
            contentUnavailableConfiguration = configuration
        }
    }

    // MARK: - Data source

    /// Shows the blocks of the page, or nothing when there is no page.
    private func show(_ page: NewsPage?, animated: Bool) {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Row>()
        var items: [Row: NewsItem] = [:]
        var blocks: [NewsPageBlock.ID: NewsPageBlock] = [:]

        // A block listed twice is shown once.
        for block in page?.blocks ?? [] where !block.isEmpty && blocks[block.id] == nil {
            blocks[block.id] = block
            let section = Section(block)
            snapshot.appendSections([section])

            if case .section(let newsSection) = block {
                // An item listed twice in a section is shown once.
                let rows = newsSection.items.compactMap { item in
                    let row = Row.item(section, item.id)
                    return items.updateValue(item, forKey: row) == nil ? row : nil
                }
                snapshot.appendItems(rows, toSection: section)
            } else {
                snapshot.appendItems([.block(section)], toSection: section)
            }
        }

        let shownRows = Set(dataSource.snapshot().itemIdentifiers)
        snapshot.reconfigureItems(snapshot.itemIdentifiers.filter { row in
            guard shownRows.contains(row) else { return false }
            switch row {
            case .item: return self.items[row] != items[row]
            case .block(let section): return self.blocks[section.id] != blocks[section.id]
            }
        })

        self.items = items
        self.blocks = blocks
        texts.removeAll()
        if case .page = source, let page {
            title = page.title
        }
        focusCandidate = nil
        dataSource.apply(snapshot, animatingDifferences: animated)
        setNeedsUpdateContentUnavailableConfiguration()
    }

    private func text(for block: NewsPageBlock.ID) -> NSAttributedString {
        if let text = texts[block] { return text }
        guard case .text(let content)? = blocks[block] else { return NSAttributedString() }
        let text = RichTextRenderer(traits: traitCollection).attributedString(for: content.text)
        texts[block] = text
        return text
    }

    private func makeDataSource() -> UICollectionViewDiffableDataSource<Section, Row> {
        let card = UICollectionView.CellRegistration<NewsCardCell, Row> { [weak self] cell, _, row in
            guard let item = self?.items[row] else { return }
            cell.configure(with: item, style: row.section.style == .items(.videos) ? .clip : .story)
        }
        let listRow = UICollectionView.CellRegistration<NewsRowCell, Row> { [weak self] cell, _, row in
            guard let item = self?.items[row] else { return }
            cell.configure(with: item)
        }
        let tile = UICollectionView.CellRegistration<NewsTileCell, Row> { [weak self] cell, _, row in
            guard let item = self?.items[row] else { return }
            cell.configure(with: item)
        }
        let text = UICollectionView.CellRegistration<NewsTextCell, Row> { [weak self] cell, _, row in
            guard let self else { return }
            cell.configure(text: text(for: row.section.id)) { [weak self] url in
                self?.openNewsLink(url)
            }
        }
        let banner = UICollectionView.CellRegistration<NewsBannerCell, Row> { [weak self] cell, _, row in
            guard case .banner(let banner)? = self?.blocks[row.section.id] else { return }
            cell.configure(with: banner)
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
            switch row.section.style {
            case .items(.hero), .items(.videos):
                collectionView.dequeueConfiguredReusableCell(using: card, for: indexPath, item: row)
            case .items(.grid):
                collectionView.dequeueConfiguredReusableCell(using: tile, for: indexPath, item: row)
            case .items(.list):
                collectionView.dequeueConfiguredReusableCell(using: listRow, for: indexPath, item: row)
            case .text:
                collectionView.dequeueConfiguredReusableCell(using: text, for: indexPath, item: row)
            case .banner:
                collectionView.dequeueConfiguredReusableCell(using: banner, for: indexPath, item: row)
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

            guard case .items(let layout) = section.style else {
                return NewsFeedLayout.block(hasHeader: section.title != nil, environment: environment)
            }
            let layoutSection = NewsFeedLayout.section(
                for: layout,
                itemCount: dataSource.snapshot().numberOfItems(inSection: section),
                hasHeader: section.title != nil,
                environment: environment
            )
            if layout == .videos {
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

    /// Where the row leads: an item to its story, a banner to its target. Text leads nowhere.
    private func target(for row: Row) -> NewsPageTarget? {
        switch row {
        case .item:
            return items[row].map(NewsPageTarget.post)
        case .block(let section):
            guard case .banner(let banner)? = blocks[section.id] else { return nil }
            return banner.target
        }
    }

    func collectionView(_ collectionView: UICollectionView, shouldHighlightItemAt indexPath: IndexPath) -> Bool {
        dataSource.itemIdentifier(for: indexPath).flatMap(target(for:)) != nil
    }

    func collectionView(_ collectionView: UICollectionView, shouldSelectItemAt indexPath: IndexPath) -> Bool {
        dataSource.itemIdentifier(for: indexPath).flatMap(target(for:)) != nil
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard let row = dataSource.itemIdentifier(for: indexPath), let target = target(for: row) else { return }
        selectedRow = row
        onOpen(target)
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
