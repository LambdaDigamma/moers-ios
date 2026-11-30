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

        let feedViewController = NewsFeedViewController { [weak self] item in
            self?.show(item)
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

    private func show(_ item: NewsItem) {

        // A clip without a story plays full screen, the way a reel does.
        if item.kind == .video, let video = item.video {
            let player = AVPlayerViewController()
            player.player = AVPlayer(url: video.url)
            navigationController.present(player, animated: true) {
                player.player?.play()
            }
            return
        }

        let articleViewController = NewsArticleViewController(item: item)

        if #available(iOS 18.0, *) {
            let feedViewController = navigationController.viewControllers.first as? NewsFeedViewController
            articleViewController.preferredTransition = .zoom { [weak feedViewController] _ in
                feedViewController?.selectedThumbnailView
            }
        }

        navigationController.pushViewController(articleViewController, animated: true)

    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
