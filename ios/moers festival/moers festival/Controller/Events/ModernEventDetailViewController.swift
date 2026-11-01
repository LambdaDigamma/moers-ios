//
//  ModernEventDetailViewController.swift
//  moers festival
//
//  Created by Lennart Fischer on 19.05.22.
//  Copyright © 2022 Code for Niederrhein. All rights reserved.
//

import Core
import UIKit
import MapKit
import Events
import Pages
import Combine
import SwiftUI
import NukeUI
import MediaLibraryKit
import OSLog
import SafariServices
import FactoryKit
import ModernNetworking

public class ModernEventDetailViewController: DefaultHostingController {
    
    @LazyInjected(\.legacyEventService) private var eventService
    
    public weak var coordinator: SharedCoordinator?

    public var showCloseButton: Bool = false

    private let viewModel: EventDetailViewModel
    
    private let favoriteEventsStore: FavoriteEventsStore?
    
    let eventID: Event.ID
    private var likeBarButtonItem: UIBarButtonItem?
    private var actionTransmitter = ActionTransmitter()
    private var cancellables = Set<AnyCancellable>()
    
    private let logger: Logger = Logger(.coreAppLifecycle)
    
    private var internalLikeState: Bool = false

#if os(iOS)
    private lazy var favoriteFeedbackGenerator: UIImpactFeedbackGenerator = {
        if #available(iOS 17.5, *) {
            return UIImpactFeedbackGenerator(style: .light, view: view)
        }
        return UIImpactFeedbackGenerator(style: .light)
    }()
#endif
    
    // MARK: - Init -
    
    public init(eventID: Event.ID) {
        self.eventID = eventID
        self.viewModel = EventDetailViewModel(eventID: eventID)
        self.favoriteEventsStore = Container.shared.favoriteEventsStore()
        
        super.init()
        
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - UIViewController Lifecycle -
    
    public override func viewDidLoad() {
        super.viewDidLoad()
        
        self.setupNavigationItems()
        self.setupListeners()
    }
    
    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
//        self.viewModel.load()
        self.viewModel.reload()
        
    }
    
    public override func hostView() -> AnyView {
        ModernEventView(
            viewModel: viewModel,
            actionTransmitter: actionTransmitter,
            showDetails: { [weak self] in self?.showMetadata() },
            updateNavigationTitle: { [weak self] in self?.navigationItem.title = $0 }
        )
        .toAnyView()
    }
    
    // MARK: - Toolbar -
    
    private func setupNavigationItems() {
        
        var rightBarButtonsItems: [UIBarButtonItem] = []
        
//        rightBarButtonsItems.append(UIBarButtonItem(
//            image: UIImage(systemName: "square.and.arrow.up"),
//            style: .plain,
//            target: self,
//            action: #selector(showSharesheet)
//        ))
        
        
        
        likeBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "heart"),
            style: .plain,
            target: self,
            action: #selector(toggleLike)
        )
        likeBarButtonItem?.accessibilityIdentifier = "EventDetail.Favorite"
        likeBarButtonItem?.accessibilityLabel = String(localized: "Favorites")
        
        rightBarButtonsItems.append(likeBarButtonItem!)

#if !os(tvOS)
        navigationItem.largeTitleDisplayMode = .never
#endif
        if #available(iOS 27, tvOS 27, *) {
            navigationItem.navigationBarMinimization.minimizationBehavior = .never
        }
        navigationItem.rightBarButtonItems = rightBarButtonsItems

        if showCloseButton {
            navigationItem.leftBarButtonItem = UIBarButtonItem(
                barButtonSystemItem: .close,
                target: self,
                action: #selector(close)
            )
        }

    }

    @objc private func close() {
        dismiss(animated: true)
    }

    // MARK: - Actions -

    @objc private func showSharesheet() {
        
        guard let page = viewModel.page, let resourceURL = page.resourceUrl else {
            return
        }
        
        guard let url = URL(string: resourceURL) else {
            return
        }

#if !os(tvOS)
        let items = [url]
        let ac = UIActivityViewController(activityItems: items, applicationActivities: nil)
        present(ac, animated: true)
#endif
        
    }
    
    @objc private func toggleLike() {

#if os(iOS)
        favoriteFeedbackGenerator.prepare()
#endif
        showIsLiked(isLiked: !internalLikeState, animated: true)
#if os(iOS)
        favoriteFeedbackGenerator.impactOccurred(intensity: internalLikeState ? 0.8 : 0.5)
#endif
        
        Task {
            do {
                let isLiked = try await favoriteEventsStore?.toggleFavoriteEvent(eventID: eventID) ?? false
                self.showIsLiked(isLiked: isLiked)
            } catch {
                self.logger.error("\(error.debugDescription)")
            }
        }
        
    }
    
    public func setupListeners() {
        
        actionTransmitter.showURL.sink { [weak self] (url: URL) in
            
            let viewController = SFSafariViewController(url: url)
            
            self?.coordinator?.rootViewController.present(viewController, animated: true)
            
        }
        .store(in: &cancellables)
        
        if let favoriteEventsStore {
            
            favoriteEventsStore
                .isLiked(eventID: eventID)
                .receive(on: DispatchQueue.main)
                .sink { [weak self] (completion: Subscribers.Completion<Error>) in
                    
                    if case .failure(let error) = completion {
                        self?.logger.error("\(error.localizedDescription)")
                    }
                    
                } receiveValue: { [weak self] (isLiked: Bool) in
                    
                    self?.showIsLiked(isLiked: isLiked)
                    
                }
                .store(in: &cancellables)
            
        }
        
    }
    
    private func showIsLiked(isLiked: Bool, animated: Bool = false) {

        guard internalLikeState != isLiked else { return }
        internalLikeState = isLiked

        let imageName = isLiked ? "heart.fill" : "heart"
        if let image = UIImage(systemName: imageName), let likeBarButtonItem {
            if animated && !UIAccessibility.isReduceMotionEnabled {
                if #available(iOS 18, tvOS 18, *) {
                    likeBarButtonItem.setSymbolImage(image, contentTransition: .replace.magic(fallback: .replace))
                } else {
                    likeBarButtonItem.setSymbolImage(image, contentTransition: .replace)
                }
            } else {
                likeBarButtonItem.image = image
            }
        }

        if isLiked {
            self.likeBarButtonItem?.accessibilityTraits.insert(.selected)
        } else {
            self.likeBarButtonItem?.accessibilityTraits.remove(.selected)
        }

    }
    
    private func showMetadata() {
        
        let metadata = EventMetadataScreen(
            viewModel: viewModel) { [weak self] (placeID: Place.ID) in
                self?.coordinator?.pushPlaceDetail(placeID: placeID)
            }
        
        let hosting = UIHostingController(rootView: metadata)
        
        hosting.modalPresentationStyle = .formSheet
        
        self.present(hosting, animated: true)
        
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}

struct ModernEventDetailViewController_Previews: PreviewProvider {
    
    static let eventService: LegacyEventService = {
        return LegacyStaticEventService()
    }()
    
    static var previews: some View {
        
        UINavigationController(
            rootViewController: ModernEventDetailViewController(
                eventID: 1
            )
        )
        .preview
        .preferredColorScheme(.dark)
        
    }
    
}
