//
//  AppUpdatePresenter.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

#if os(iOS)
import Combine
import SwiftUI
import UIKit

/// Shows the state of an `AppUpdateController` on a tab bar controller: the optional update as a
/// banner, the forced update as a sheet.
@MainActor
public final class AppUpdatePresenter: NSObject, UIAdaptivePresentationControllerDelegate {
    /// Asks the app to take down a presentation that would sit under the forced sheet, such as a
    /// persistent map drawer. The app calls the completion once it is gone.
    public var suspendCompetingPresentation: ((@escaping () -> Void) -> Void)?
    /// Tells the app that the forced sheet is gone and a suspended presentation may return.
    public var resumeCompetingPresentation: (() -> Void)?

    /// Whether a forced sheet is requested, on screen or in transition.
    public var isForcedSheetActive: Bool {
        desiredForcedSheet != nil || forcedSheetTransitionIsInProgress
    }

    private let controller: AppUpdateController
    private weak var tabBarController: UITabBarController?
    private let copy: AppUpdateCopy
    private var cancellables = Set<AnyCancellable>()

    private var bannerController: UIHostingController<AppUpdateBannerView>?
    private var sheetController: AppUpdateSheetHostingController?
    private weak var detailsController: AppUpdateSheetHostingController?
    private var desiredForcedSheet: AppUpdatePresentation?
    private var forcedSheetTransitionIsInProgress = false

    public init(
        controller: AppUpdateController,
        tabBarController: UITabBarController,
        copy: AppUpdateCopy = AppUpdateCopy()
    ) {
        self.controller = controller
        self.tabBarController = tabBarController
        self.copy = copy
    }

    /// Starts observing the controller and checks for an update now and whenever the app becomes active.
    public func start() {
        guard cancellables.isEmpty else { return }

        controller.bannerPublisher
            .sink { [weak self] presentation in
                self?.updateBanner(presentation)
            }
            .store(in: &cancellables)

        controller.forcedSheetPublisher
            .sink { [weak self] presentation in
                self?.updateForcedSheet(presentation)
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)
            .sink { [weak self, controller] _ in
                // Also retries a sheet that could not be presented or lost its presenter.
                self?.reconcileForcedSheet()
                Task { await controller.refreshIfStale() }
            }
            .store(in: &cancellables)

        Task { [controller] in
            await controller.refresh()
        }
    }

    private func openStore(_ url: URL) {
        tabBarController?.view.window?.windowScene?.open(url, options: nil)
    }

    // MARK: - Banner

    /// Temporarily hides the banner without dismissing the update.
    public var isBannerHidden = false {
        didSet {
            guard oldValue != isBannerHidden else { return }
            updateBanner(controller.banner)
        }
    }

    private func updateBanner(_ presentation: AppUpdatePresentation?) {
        guard let tabBarController else { return }

        guard !isBannerHidden, let presentation else {
            removeBanner(from: tabBarController)
            return
        }

        let usesAccessory: Bool
        if #available(iOS 26.0, *) { usesAccessory = true } else { usesAccessory = false }

        let rootView = AppUpdateBannerView(
            presentation: presentation,
            copy: copy,
            style: usesAccessory ? .accessory : .floating,
            onShowDetails: { [weak self] in self?.showBannerDetails(presentation) },
            onUpdate: { [weak self] url in self?.openStore(url) },
            onClose: { [controller] in controller.dismissBanner() }
        )

        if let bannerController {
            bannerController.rootView = rootView
        } else {
            let hostingController = UIHostingController(rootView: rootView)
            hostingController.view.backgroundColor = .clear
            bannerController = hostingController

            if #available(iOS 26.0, *) {
                tabBarController.setBottomAccessory(UITabAccessory(contentView: hostingController.view), animated: true)
            } else {
                addFloatingBanner(hostingController, to: tabBarController)
            }
        }

        updateFloatingBannerInset(in: tabBarController)
    }

    /// Tapping the banner opens the same sheet as a forced update, in its closable form.
    private func showBannerDetails(_ presentation: AppUpdatePresentation) {
        guard detailsController?.presentingViewController == nil,
              let presenter = topPresentedController() else { return }

        let rootView = AppUpdateSheetView(
            presentation: presentation,
            copy: copy,
            onUpdate: { [weak self] url in self?.openStore(url) },
            onClose: { [weak self] in self?.detailsController?.dismiss(animated: true) }
        )
        let hostingController = AppUpdateSheetHostingController(rootView: rootView)
        detailsController = hostingController
        presenter.present(hostingController, animated: true)
    }

    private func removeBanner(from tabBarController: UITabBarController) {
        guard let bannerController else { return }
        self.bannerController = nil
        detailsController?.dismiss(animated: true)

        if #available(iOS 26.0, *) {
            tabBarController.setBottomAccessory(nil, animated: true)
        } else {
            bannerController.willMove(toParent: nil)
            bannerController.view.removeFromSuperview()
            bannerController.removeFromParent()
            tabBarController.additionalSafeAreaInsets.bottom = 0
        }
    }

    private static let floatingBannerMargin: CGFloat = 12
    private static let floatingBannerSpacing: CGFloat = 8

    private func addFloatingBanner(
        _ hostingController: UIHostingController<AppUpdateBannerView>,
        to tabBarController: UITabBarController
    ) {
        let container: UIView = tabBarController.view
        let bannerView: UIView = hostingController.view
        hostingController.sizingOptions = .intrinsicContentSize
        bannerView.translatesAutoresizingMaskIntoConstraints = false

        tabBarController.addChild(hostingController)
        container.addSubview(bannerView)

        let safeArea = container.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            bannerView.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: Self.floatingBannerMargin),
            bannerView.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -Self.floatingBannerMargin),
            bannerView.bottomAnchor.constraint(
                equalTo: tabBarController.tabBar.topAnchor,
                constant: -Self.floatingBannerSpacing
            )
        ])

        hostingController.didMove(toParent: tabBarController)
    }

    /// Before iOS 26 the banner covers content, so the tabs get a matching bottom inset.
    private func updateFloatingBannerInset(in tabBarController: UITabBarController) {
        if #available(iOS 26.0, *) { return }
        guard let bannerController else { return }

        let container: UIView = tabBarController.view
        let width = container.bounds.width - 2 * Self.floatingBannerMargin
        guard width > 0 else { return }

        let size = bannerController.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
        tabBarController.additionalSafeAreaInsets.bottom = ceil(size.height) + 2 * Self.floatingBannerSpacing
    }

    // MARK: - Forced sheet

    /// Requests the forced sheet for `presentation`, or its removal for `nil`. The latest request wins.
    public func updateForcedSheet(_ presentation: AppUpdatePresentation?) {
        desiredForcedSheet = presentation
        reconcileForcedSheet()
    }

    private func reconcileForcedSheet() {
        guard !forcedSheetTransitionIsInProgress else { return }

        // A sheet whose presenter was dismissed is gone without a delegate callback.
        if sheetController?.presentingViewController == nil {
            sheetController = nil
        }

        if let sheetController {
            if let desiredForcedSheet {
                sheetController.update(with: sheetView(for: desiredForcedSheet))
                sheetController.isModalInPresentation = !desiredForcedSheet.allowsDismissal
            } else {
                forcedSheetTransitionIsInProgress = true
                sheetController.dismiss(animated: true) { [weak self] in
                    guard let self else { return }
                    self.sheetController = nil
                    self.forcedSheetTransitionIsInProgress = false
                    self.reconcileForcedSheet()
                }
            }
            return
        }

        guard desiredForcedSheet != nil else {
            resumeCompetingPresentation?()
            return
        }

        forcedSheetTransitionIsInProgress = true

        guard let suspendCompetingPresentation else {
            presentLatestForcedSheet()
            return
        }

        suspendCompetingPresentation { [weak self] in
            self?.presentLatestForcedSheet()
        }
    }

    private func presentLatestForcedSheet() {
        guard let desiredForcedSheet else {
            forcedSheetTransitionIsInProgress = false
            resumeCompetingPresentation?()
            return
        }

        // Without a window UIKit drops the presentation; the next activation tries again.
        guard let presenter = topPresentedController(), presenter.viewIfLoaded?.window != nil else {
            forcedSheetTransitionIsInProgress = false
            return
        }

        if let coordinator = presenter.transitionCoordinator {
            coordinator.animate(alongsideTransition: nil) { [weak self] _ in
                self?.presentLatestForcedSheet()
            }
            return
        }

        let hostingController = AppUpdateSheetHostingController(rootView: sheetView(for: desiredForcedSheet))
        hostingController.isModalInPresentation = !desiredForcedSheet.allowsDismissal
        hostingController.presentationController?.delegate = self
        sheetController = hostingController

        presenter.present(hostingController, animated: true) { [weak self] in
            guard let self else { return }
            self.forcedSheetTransitionIsInProgress = false
            self.reconcileForcedSheet()
        }
    }

    /// The sheet goes on top of whatever is already presented, so nothing else has to be dismissed.
    private func topPresentedController() -> UIViewController? {
        var top: UIViewController? = tabBarController
        while let presented = top?.presentedViewController, !presented.isBeingDismissed {
            top = presented
        }
        return top
    }

    private func sheetView(for presentation: AppUpdatePresentation) -> AppUpdateSheetView {
        AppUpdateSheetView(
            presentation: presentation,
            copy: copy,
            onUpdate: { [weak self] url in self?.openStore(url) },
            onClose: { [controller] in controller.dismissForcedSheet() }
        )
    }

    public func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        guard presentationController.presentedViewController === sheetController else { return }

        sheetController = nil
        desiredForcedSheet = nil
        controller.dismissForcedSheet()
        resumeCompetingPresentation?()
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
#endif
