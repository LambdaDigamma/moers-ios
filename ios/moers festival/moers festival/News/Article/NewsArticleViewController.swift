//
//  NewsArticleViewController.swift
//  moers festival
//

import UIKit
import AVKit
import FactoryKit

/// One news item: its picture or clip, the headline and the blocks of its body.
final class NewsArticleViewController: UIViewController, UICollectionViewDelegate {

    private nonisolated enum Section: Hashable, Sendable {
        /// The picture or clip at the top, from edge to edge.
        case cover
        /// Blocks in the reading column. The number keeps runs before and after a gallery apart.
        case body(Int)
        /// The pictures of one gallery block, paging sideways.
        case gallery(block: Int)
    }

    private nonisolated enum Row: Hashable, Sendable {
        case cover
        case headline
        case block(Int)
        case galleryImage(block: Int, index: Int)
        case source
    }

    private let itemID: NewsItem.ID
    private let service: any NewsService
    private var article: NewsArticle?
    private var coverPhoto: (url: URL, image: UIImage)?
    private var loadError: (any Error)?
    private var loadTask: Task<Void, Never>?

    /// Built text by row, for the current text size.
    private var texts: [Row: NSAttributedString] = [:]
    private var players: [Row: AVPlayerViewController] = [:]

    private lazy var collectionView = UICollectionView(frame: .zero, collectionViewLayout: makeLayout())
    private lazy var dataSource = makeDataSource()

    /// Shows an item from the feed at once and loads its body.
    convenience init(item: NewsItem, preview: UIImage? = nil) {
        self.init(itemID: item.id)
        if let preview, let url = item.image?.url { coverPhoto = (url, preview) }
        // The summary stands in for the body until it has loaded.
        article = NewsArticle(item: item, blocks: item.summary.map { [.text(RichText(plainText: $0))] } ?? [])
    }

    convenience init(itemID: NewsItem.ID) {
        self.init(itemID: itemID, service: Container.shared.newsService())
    }

    init(itemID: NewsItem.ID, service: any NewsService) {
        self.itemID = itemID
        self.service = service
        super.init(nibName: nil, bundle: nil)
        navigationItem.largeTitleDisplayMode = .never
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    nonisolated deinit {
        loadTask?.cancel()
    }

    // MARK: - UIViewController Lifecycle

    override func loadView() {
        view = collectionView
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        collectionView.allowsSelection = false
        collectionView.delegate = self
        // Inline pictures take their proportions when they load, which changes a constraint in the cell.
        collectionView.selfSizingInvalidation = .enabledIncludingConstraints
        if #available(iOS 26.0, *) {
            collectionView.topEdgeEffect.style = .soft
        }
        _ = dataSource

        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (self: Self, _) in
            self.texts.removeAll()
            var snapshot = self.dataSource.snapshot()
            snapshot.reconfigureItems(snapshot.itemIdentifiers)
            self.dataSource.apply(snapshot, animatingDifferences: false)
        }

        showArticle()
        load()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateCoverBackground()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        players.values.forEach { $0.player?.pause() }
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        updateCoverBackground()
    }

    private var visibleCover: NewsCoverCell? {
        guard let path = dataSource.indexPath(for: .cover) else { return nil }
        return collectionView.cellForItem(at: path) as? NewsCoverCell
    }

    private func updateCoverBackground() {
        guard let cover = visibleCover else { return }
        let bounds = collectionView.bounds
        let frame = cover.convert(cover.bounds, to: collectionView)
        let left = max(0, frame.minX - bounds.minX)
        let right = max(0, bounds.maxX - frame.maxX)
        let safe = collectionView.safeAreaInsets
        // Extend across system bars on either side. Keep the margins of a wide reading column.
        cover.extendBackground(by: UIEdgeInsets(
            top: max(collectionView.adjustedContentInset.top, -bounds.minY),
            left: left <= safe.left + 1 ? left : 0,
            bottom: 0,
            right: right <= safe.right + 1 ? right : 0
        ))
    }

    func coverAlignmentRect(for thumbnail: UIImageView) -> CGRect? {
        view.layoutIfNeeded()
        guard let cover = visibleCover else { return nil }
        cover.layoutIfNeeded()
        return cover.alignmentRect(for: thumbnail, in: view)
    }

    private func coverAspectRatio(for image: ContentImage) -> CGFloat {
        if let coverPhoto, coverPhoto.url == image.url, coverPhoto.image.size.height > 0 {
            return coverPhoto.image.size.width / coverPhoto.image.size.height
        }
        return image.aspectRatio ?? 4.0 / 5.0
    }

    // MARK: - Loading

    private func load() {
        loadTask?.cancel()
        loadError = nil
        setNeedsUpdateContentUnavailableConfiguration()

        loadTask = Task { [weak self, service, itemID] in
            do {
                let loaded = try await service.article(id: itemID)
                guard !Task.isCancelled, let self else { return }
                // An item opened from the feed keeps its summary when the server has no body for it.
                if article == nil || !loaded.blocks.isEmpty {
                    article = loaded
                    showArticle()
                }
            } catch {
                guard !Task.isCancelled else { return }
                self?.loadError = error
            }
            self?.setNeedsUpdateContentUnavailableConfiguration()
        }
    }

    override func updateContentUnavailableConfiguration(using state: UIContentUnavailableConfigurationState) {
        if article != nil {
            contentUnavailableConfiguration = nil
        } else if loadError == nil {
            contentUnavailableConfiguration = UIContentUnavailableConfiguration.loading()
        } else {
            var configuration = UIContentUnavailableConfiguration.empty()
            configuration.image = UIImage(systemName: "wifi.exclamationmark")
            configuration.text = String(localized: "News could not be loaded")
            configuration.secondaryText = String(localized: "Check your connection and try again.")
            configuration.button.title = String(localized: "Try Again")
            configuration.buttonProperties.primaryAction = UIAction { [weak self] _ in self?.load() }
            contentUnavailableConfiguration = configuration
        }
    }

    // MARK: - Data source

    private func showArticle() {
        guard let article else { return }
        let item = article.item

        if let url = item.url, navigationItem.rightBarButtonItem == nil {
            navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .action, primaryAction: UIAction { [weak self] _ in
                let sheet = UIActivityViewController(activityItems: [url], applicationActivities: nil)
                sheet.popoverPresentationController?.barButtonItem = self?.navigationItem.rightBarButtonItem
                self?.present(sheet, animated: true)
            })
        }

        var snapshot = NSDiffableDataSourceSnapshot<Section, Row>()
        if item.video != nil || item.image != nil {
            snapshot.appendSections([.cover])
            snapshot.appendItems([.cover])
        }

        // Rows in the reading column collect in a body section; a gallery ends it and starts the next.
        var body: [Row] = [.headline]
        var bodyCount = 0
        func closeBody() {
            guard !body.isEmpty else { return }
            snapshot.appendSections([.body(bodyCount)])
            snapshot.appendItems(body)
            bodyCount += 1
            body = []
        }

        for (index, block) in article.blocks.enumerated() {
            if case .gallery(let images) = block {
                closeBody()
                snapshot.appendSections([.gallery(block: index)])
                snapshot.appendItems(images.indices.map { Row.galleryImage(block: index, index: $0) })
            } else {
                body.append(.block(index))
            }
        }
        if item.url != nil {
            body.append(.source)
        }
        closeBody()

        // Rows are named by position, so the content behind a row can have changed.
        texts.removeAll()
        snapshot.reconfigureItems(snapshot.itemIdentifiers.filter { dataSource.indexPath(for: $0) != nil })
        dataSource.apply(snapshot, animatingDifferences: false)
    }

    private func text(for row: Row) -> NSAttributedString {
        if let text = texts[row] { return text }
        let renderer = RichTextRenderer(traits: traitCollection)
        let text: NSAttributedString
        switch (row, article) {
        case (.headline, let article?):
            // The title of an Instagram post is the start of its caption, which follows in full.
            text = renderer.headline(title: article.item.kind == .instagram ? nil : article.item.title, meta: article.item.metaText)
        case (.block(let index), let article?):
            switch article.blocks[index] {
            case .text(let document): text = renderer.attributedString(for: document)
            case .quote(let quote, let source): text = renderer.quote(text: quote, source: source)
            default: text = NSAttributedString()
            }
        default:
            text = NSAttributedString()
        }
        texts[row] = text
        return text
    }

    private func playerView(for row: Row, video: ContentVideo) -> UIView {
        if let player = players[row] { return player.view }
        let controller = AVPlayerViewController()
        controller.player = AVPlayer(url: video.url)
        addChild(controller)
        controller.didMove(toParent: self)
        players[row] = controller
        return controller.view
    }

    private func makeDataSource() -> UICollectionViewDiffableDataSource<Section, Row> {
        let open: (URL) -> Void = { [weak self] url in self?.openNewsLink(url) }

        let text = UICollectionView.CellRegistration<NewsTextCell, Row> { [weak self] cell, _, row in
            guard let self else { return }
            cell.configure(text: text(for: row), isHeader: row == .headline, openLink: open)
        }
        let picture = UICollectionView.CellRegistration<NewsPictureCell, Row> { [weak self] cell, _, row in
            guard let article = self?.article else { return }
            switch row {
            case .block(let index):
                if case .image(let image, let caption) = article.blocks[index] { cell.configure(image: image, caption: caption, cornerRadius: 12) }
            case .galleryImage(let block, let index):
                if case .gallery(let images) = article.blocks[block] { cell.configure(image: images[index], caption: nil, cornerRadius: 12, fills: true) }
            default:
                break
            }
        }
        let cover = UICollectionView.CellRegistration<NewsCoverCell, Row> { [weak self] cell, _, _ in
            guard let self, let image = article?.item.image else { return }
            let preview = coverPhoto?.url == image.url ? coverPhoto?.image : nil
            cell.configure(image: image, preview: preview) { [weak self] photo in
                guard let self, article?.item.image?.url == image.url else { return }
                let previousRatio = coverAspectRatio(for: image)
                coverPhoto = (image.url, photo)
                // A direct link can open without dimensions or a thumbnail.
                if abs(coverAspectRatio(for: image) - previousRatio) > 0.001 {
                    collectionView.collectionViewLayout.invalidateLayout()
                }
            }
        }
        let clip = UICollectionView.CellRegistration<NewsClipCell, Row> { [weak self] cell, _, row in
            guard let self, let article else { return }
            if row == .cover, let video = article.item.video {
                cell.configure(video: video, caption: nil, cornerRadius: 0, playerView: playerView(for: row, video: video))
            } else if case .block(let index) = row, case .video(let video, let caption) = article.blocks[index] {
                cell.configure(video: video, caption: caption, cornerRadius: 12, playerView: playerView(for: row, video: video))
            }
        }
        let link = UICollectionView.CellRegistration<NewsLinkCell, Row> { [weak self] cell, _, row in
            guard let article = self?.article else { return }
            if case .block(let index) = row, case .link(let link) = article.blocks[index] {
                cell.configure(link: link, open: open)
            } else if row == .source, let url = article.item.url {
                cell.configure(link: ContentLink(title: article.item.openLinkTitle, url: url), open: open)
            }
        }

        return UICollectionViewDiffableDataSource<Section, Row>(collectionView: collectionView) { [weak self] collectionView, indexPath, row in
            let block: ContentBlock? = if case .block(let index) = row { self?.article?.blocks[index] } else { nil }
            switch (row, block) {
            case (.cover, _) where self?.article?.item.video != nil, (_, .video):
                return collectionView.dequeueConfiguredReusableCell(using: clip, for: indexPath, item: row)
            case (.cover, _):
                return collectionView.dequeueConfiguredReusableCell(using: cover, for: indexPath, item: row)
            case (.galleryImage, _), (_, .image):
                return collectionView.dequeueConfiguredReusableCell(using: picture, for: indexPath, item: row)
            case (.source, _), (_, .link):
                return collectionView.dequeueConfiguredReusableCell(using: link, for: indexPath, item: row)
            default:
                return collectionView.dequeueConfiguredReusableCell(using: text, for: indexPath, item: row)
            }
        }
    }

    // MARK: - Layout

    private func makeLayout() -> UICollectionViewLayout {
        UICollectionViewCompositionalLayout { [weak self] index, environment in
            guard let self, let section = dataSource.sectionIdentifier(for: index) else { return nil }

            let width = environment.container.effectiveContentSize.width
            // Text keeps to a column that is comfortable to read.
            let margin = max(20, (width - 680) / 2)

            switch section {
            case .cover:
                // On a wide screen the cover joins the reading column in place of spanning the window.
                let inset = width > 720 ? margin : 0
                let layoutSection: NSCollectionLayoutSection
                if let item = article?.item, item.video == nil, let image = item.image {
                    let available = environment.container.effectiveContentSize
                    let height = min((width - 2 * inset) / coverAspectRatio(for: image), available.height)
                    layoutSection = Self.stack(spacing: 0, height: .absolute(max(1, height)))
                } else {
                    layoutSection = Self.stack(spacing: 0)
                }
                layoutSection.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: inset, bottom: 20, trailing: inset)
                return layoutSection
            case .body:
                let layoutSection = Self.stack(spacing: 20)
                layoutSection.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: margin, bottom: 24, trailing: margin)
                return layoutSection
            case .gallery:
                let pageWidth = min(width - 2 * margin - 28, 520)
                let item = NSCollectionLayoutItem(
                    layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .fractionalHeight(1))
                )
                let group = NSCollectionLayoutGroup.horizontal(
                    layoutSize: NSCollectionLayoutSize(widthDimension: .absolute(pageWidth), heightDimension: .absolute((pageWidth * 0.75).rounded())),
                    subitems: [item]
                )
                let layoutSection = NSCollectionLayoutSection(group: group)
                layoutSection.interGroupSpacing = 12
                layoutSection.orthogonalScrollingBehavior = .groupPaging
                layoutSection.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: margin, bottom: 24, trailing: margin)
                return layoutSection
            }
        }
    }

    /// Rows on top of each other, each as tall as its content.
    private static func stack(spacing: CGFloat, height: NSCollectionLayoutDimension = .estimated(200)) -> NSCollectionLayoutSection {
        let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: height)
        let group = NSCollectionLayoutGroup.vertical(layoutSize: size, subitems: [NSCollectionLayoutItem(layoutSize: size)])
        let section = NSCollectionLayoutSection(group: group)
        section.interGroupSpacing = spacing
        return section
    }

}
