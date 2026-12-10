//
//  NewsCoordinator.swift
//  moers festival
//
//  Created by Lennart Fischer on 07.04.19.
//  Copyright © 2019 CodeForNiederrhein. All rights reserved.
//

import UIKit
import AVKit
import AppScaffold

public class NewsCoordinator: Coordinator {

    public var navigationController: CoordinatedNavigationController
    public var rootViewController: UIViewController { navigationController }
    public var tabBarItem: UITabBarItem? { rootViewController.tabBarItem }

    // MARK: - Setup

    public init(navigationController: CoordinatedNavigationController = CoordinatedNavigationController()) {

        self.navigationController = navigationController

        self.navigationController.navigationBar.prefersLargeTitles = true
        self.navigationController.coordinator = self
        self.navigationController.menuItem = makeMenuItem()

        let feedViewController = NewsFeedViewController { [weak self] target in
            self?.open(target)
        }

        feedViewController.title = self.navigationController.menuItem?.title

        self.navigationController.viewControllers = [feedViewController]

    }

    private func makeMenuItem() -> MenuItem {

        return MenuItem(
            title: AppStrings.News.title,
            image: UIImage(systemName: "newspaper"),
            accessibilityIdentifier: AccessibilityIdentifiers.Menu.news
        )

    }

    // MARK: - Navigation Actions

    /// Opens a post by its identifier, as a link into the app does.
    public func showPost(postID: Int, animated: Bool = true) {

        navigationController.pushViewController(NewsArticleViewController(itemID: postID), animated: animated)

    }

    /// Opens where a tap on a page leads: a link as the news open links, a post in its story,
    /// a page on top of the one that was tapped.
    func open(_ target: NewsPageTarget, animated: Bool = true) {

        switch target {
            case .url(let url):
                navigationController.openNewsLink(url)
            case .post(let item):
                show(item, animated: animated)
            case .page(let page):
                let pageViewController = NewsFeedViewController(source: .page(page.id)) { [weak self] target in
                    self?.open(target)
                }
                pageViewController.title = page.title
                navigationController.pushViewController(pageViewController, animated: animated)
        }

    }

    private func show(_ item: NewsItem, animated: Bool) {

        // A clip without a story plays full screen, the way a reel does.
        if item.kind == .video, let video = item.video {
            let player = AVPlayerViewController()
            player.player = AVPlayer(url: video.url)
            navigationController.present(player, animated: animated) {
                player.player?.play()
            }
            return
        }

        let page = navigationController.topViewController as? NewsFeedViewController
        let thumbnail = page?.selectedThumbnailView
        let url = item.image?.url
        let preview = thumbnail?.url == url && item.video == nil ? thumbnail?.image : nil
        let article = NewsArticleViewController(item: item, preview: preview)

        if #available(iOS 18.0, *), preview != nil, !UIAccessibility.isReduceMotionEnabled {
            let options = UIViewController.Transition.ZoomOptions()
            options.interactiveDismissShouldBegin = { context in
                // Vertical drags belong to the article, including a pull from its top edge.
                context.willBegin && abs(context.velocity.dx) > abs(context.velocity.dy)
            }
            options.alignmentRectProvider = { context in
                guard let article = context.zoomedViewController as? NewsArticleViewController,
                      let source = context.sourceView as? UIImageView else { return nil }
                return article.coverAlignmentRect(for: source)
            }
            article.preferredTransition = .zoom(options: options) { [weak page] _ in
                guard let source = page?.selectedThumbnailView, source.url == url else { return nil }
                return source
            }
        }

        navigationController.pushViewController(article, animated: animated)

    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
