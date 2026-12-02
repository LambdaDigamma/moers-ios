import Events
import FactoryKit
import FestivalAPI
import MediaLibraryKit
import GRDB
import Pages
import SwiftUI
import UIKit
import XCTest
@testable import moers_festival

@MainActor
final class EventDetailPresentationTests: XCTestCase {
    private var model: EventDetailViewModel!
    private var imageURL: URL!

    override func setUp() async throws {
        try await super.setUp()
        let queue = try DatabaseQueue()
        let database = try AppDatabase(queue)
        let repository = EventRepository(
            store: EventStore(writer: database.dbWriter, reader: database.reader),
            service: StaticEventService(events: .success([])), pageStore: nil
        )
        Container.shared.eventRepository.register { repository }
        model = EventDetailViewModel(eventID: nil)
        model.event = Event(id: 10, name: "Event with a long, wrapping title")
        imageURL = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).png")
        let image = UIGraphicsImageRenderer(size: CGSize(width: 320, height: 180)).image { context in
            UIColor.systemBlue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 320, height: 180))
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 45, width: 320, height: 6))
        }
        try XCTUnwrap(image.pngData()).write(to: imageURL)
    }

    override func tearDown() async throws {
        model = nil
        try FileManager.default.removeItem(at: imageURL)
        imageURL = nil
        Container.shared.eventRepository.reset()
        Container.shared.favoriteEventsStore.reset()
        try await super.tearDown()
    }

    func testNativeTitleAppearsAfterArtworkAndClearsOnReturn() async throws {
        showArtwork(true)
        model.content = EventContent(body: makeBody())
        let navigation = UINavigationController()
        let hosted = UIHostingController(rootView: ModernEventView(
            viewModel: model, actionTransmitter: ActionTransmitter(),
            updateNavigationTitle: { [weak navigation] title in
                navigation?.topViewController?.navigationItem.title = title
            }
        ))
        hosted.navigationItem.largeTitleDisplayMode = .never
        hosted.navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "heart"), style: .plain, target: nil, action: nil
        )
        navigation.setViewControllers([hosted], animated: false)
        let navigationItem = hosted.navigationItem
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let previousKeyWindow = scene.windows.first(where: \.isKeyWindow)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        defer {
            window.isHidden = true
            window.rootViewController = nil
            previousKeyWindow?.makeKey()
        }
        await settle(window)
        let scroll = try XCTUnwrap(descendants(of: hosted.view).compactMap { $0 as? UIScrollView }.first)
        for _ in 0..<20 where scroll.contentSize.height < scroll.bounds.height * 2 {
            await settle(window)
        }
        XCTAssertGreaterThan(scroll.contentSize.height, scroll.bounds.height * 2)
        XCTAssertNil(navigationItem.title)

        scroll.setContentOffset(CGPoint(x: 0, y: 20), animated: false)
        await settle(window)
        XCTAssertNil(navigationItem.title, "A partial scroll must keep the artwork clear.")

        let bodyOffset = scroll.contentSize.height / 2
        scroll.setContentOffset(CGPoint(x: 0, y: bodyOffset), animated: false)
        await settle(window)
        XCTAssertEqual(navigationItem.title, model.event?.name)

        for offset in [bodyOffset + 50, bodyOffset - 50] {
            scroll.setContentOffset(CGPoint(x: 0, y: offset), animated: false)
            await settle(window)
            XCTAssertEqual(navigationItem.title, model.event?.name)
        }

        scroll.setContentOffset(CGPoint(x: 0, y: -scroll.adjustedContentInset.top), animated: false)
        await settle(window)
        XCTAssertNil(navigationItem.title)

        scroll.setContentOffset(CGPoint(x: 0, y: bodyOffset), animated: false)
        await settle(window)
        XCTAssertEqual(navigationItem.title, model.event?.name)

        showArtwork(false)
        await settle(window)
        XCTAssertNil(navigationItem.title, "Removing the artwork must clear the scrolled title.")
    }

    func testMissingArtworkKeepsNativeTitleHiddenAfterEventChanges() async {
        let navigationItem = UINavigationItem(title: "Previous event")
        let hosted = UIHostingController(rootView: ModernEventView(
            viewModel: model, actionTransmitter: ActionTransmitter(),
            updateNavigationTitle: { navigationItem.title = $0 }
        ))
        let window = mount(hosted)
        defer { window.isHidden = true }
        await settle(window)
        XCTAssertNil(navigationItem.title)

        model.event?.name = "Updated event"
        await settle(window)
        XCTAssertNil(navigationItem.title)
    }

    func testPullStretchesArtworkAndExtensionWithoutChangingLayout() async throws {
        showArtwork(true)
        model.content = EventContent(body: makeBody())
        let hosted = UIHostingController(rootView: ModernEventView(
            viewModel: model, actionTransmitter: ActionTransmitter()
        ))
        let container = makeContainer(hosted)
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let previousKeyWindow = scene.windows.first(where: \.isKeyWindow)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = container
        window.makeKeyAndVisible()
        defer {
            window.isHidden = true
            window.rootViewController = nil
            previousKeyWindow?.makeKey()
        }
        hosted.view.autoresizingMask = []
        hosted.view.frame = CGRect(x: 0, y: 0, width: 320, height: 600)
        for trailingInset in [true, false] {
            hosted.additionalSafeAreaInsets = UIEdgeInsets(
                top: 0, left: trailingInset ? 0 : 50, bottom: 0, right: trailingInset ? 50 : 0
            )
            await settle(window)
            let scroll = try XCTUnwrap(descendants(of: hosted.view).compactMap { $0 as? UIScrollView }.first)
            scroll.showsVerticalScrollIndicator = false
            XCTAssertTrue(scroll.alwaysBounceVertical, "Short event pages must still support a pull.")
            try await assertArtworkPulls(
                in: window, scroll: scroll,
                safeFrame: hosted.view.safeAreaLayoutGuide.layoutFrame, trailingInset: trailingInset
            )
        }
    }

    func testArtworkHeightRespondsToViewportWithoutChangingScrollPosition() async throws {
        showArtwork(true)
        model.content = EventContent(body: makeBody())
        let hosted = UIHostingController(rootView: ModernEventView(
            viewModel: model, actionTransmitter: ActionTransmitter()
        ))
        let container = makeContainer(hosted)
        let window = mount(container)
        defer { window.isHidden = true }
        hosted.view.frame = CGRect(x: 0, y: 0, width: 600, height: 800)
        await settle(window)
        let scroll = try XCTUnwrap(descendants(of: hosted.view).compactMap { $0 as? UIScrollView }.first)
        let tallContentHeight = scroll.contentSize.height
        let offset = scroll.contentOffset

        hosted.view.frame.size.height = 300
        await settle(window)
        XCTAssertLessThan(scroll.contentSize.height, tallContentHeight)
        XCTAssertEqual(scroll.contentOffset.y, offset.y, accuracy: 0.5)

        hosted.view.frame.size.height = 800
        await settle(window)
        XCTAssertEqual(scroll.contentSize.height, tallContentHeight, accuracy: 0.5)
    }

    func testScrollViewExtendsUnderBarsWithAsymmetricSafeAreas() async throws {
        showArtwork(true)
        model.content = EventContent(body: makeBody())
        let hosted = UIHostingController(rootView: ModernEventView(
            viewModel: model, actionTransmitter: ActionTransmitter()
        ))
        hosted.additionalSafeAreaInsets = UIEdgeInsets(top: 80, left: 40, bottom: 20, right: 90)
        let window = mount(hosted)
        defer { window.isHidden = true }
        await settle(window)
        let scroll = try XCTUnwrap(descendants(of: hosted.view).compactMap { $0 as? UIScrollView }.first)
        let frame = scroll.convert(scroll.bounds, to: hosted.view)

        XCTAssertEqual(frame.minX, hosted.view.bounds.minX, accuracy: 0.5)
        XCTAssertEqual(frame.minY, hosted.view.bounds.minY, accuracy: 0.5)
        XCTAssertEqual(frame.width, hosted.view.bounds.width, accuracy: 0.5)
        XCTAssertEqual(frame.height, hosted.view.bounds.height, accuracy: 0.5)
        if #available(iOS 26, *) {
            XCTAssertEqual(scroll.adjustedContentInset.top, 0, accuracy: 0.5)
        } else {
            XCTAssertGreaterThan(scroll.adjustedContentInset.top, 0)
        }
    }

    private func assertArtworkPulls(
        in window: UIWindow, scroll: UIScrollView, safeFrame: CGRect, trailingInset: Bool
    ) async throws {
        let column = Int(safeFrame.midX)
        var before = snapshot(window, name: "Artwork before pull")
        for _ in 0..<10 {
            let color = try rgba(before, x: column, y: 100)
            if Int(color[2]) - Int(color[0]) > 40 { break }
            await settle(window)
            before = snapshot(window, name: "Artwork loaded")
        }
        let originalMarker = try XCTUnwrap(firstRedRow(before, x: column))
        let originalContentSize = scroll.contentSize
        let originalOffset = scroll.contentOffset
        let headerHeight = safeFrame.width * 9 / 16

        for distance in [30.0, 120.0, 240.0] {
            scroll.setContentOffset(CGPoint(x: 0, y: originalOffset.y - distance), animated: false)
            await settle(window)
            let pulled = snapshot(window, name: "Artwork pull \(Int(distance)), trailing inset \(trailingInset)")
            let pull = originalOffset.y - scroll.contentOffset.y
            XCTAssertEqual(pull, distance, accuracy: 0.5)
            XCTAssertEqual(scroll.contentSize, originalContentSize)
            let pulledMarker = try XCTUnwrap(firstRedRow(pulled, x: column))
            XCTAssertEqual(CGFloat(pulledMarker), CGFloat(originalMarker) * (1 + pull / headerHeight), accuracy: 3)
            let row = Int((headerHeight + pull) * 0.6)
            for x in [column, trailingInset ? 310 : 10] {
                if #unavailable(iOS 26), x != column { continue }
                let color = try rgba(pulled, x: x, y: row)
                XCTAssertGreaterThan(Int(color[2]) - Int(color[0]), 40, "Artwork must fill the pulled top and side region.")
            }
            if #available(iOS 26, *) {
                // The last column is the view's anti-aliased edge, not part of the image row.
                let colors = try (0..<Int(scroll.bounds.width) - 1).map { try rgba(pulled, x: $0, y: row) }
                for (x, (previous, current)) in zip(colors, colors.dropFirst()).enumerated() {
                    let delta = zip(previous, current).prefix(3).map { abs(Int($0.0) - Int($0.1)) }.max() ?? 0
                    XCTAssertLessThan(delta, 48, "The uniform image row must have no sharp seam, including displaced seams (x \(x + 1), row \(row): \(previous) → \(current)).")
                }
            }
        }

        scroll.setContentOffset(originalOffset, animated: false)
        await settle(window)
        let returned = snapshot(window, name: "Artwork after release")
        XCTAssertEqual(try firstRedRow(returned, x: column), originalMarker)
        XCTAssertEqual(scroll.contentSize, originalContentSize)
    }

    /// Puts the artwork on the event, where the detail reads it from.
    private func showArtwork(_ isShown: Bool) {
        let image = Components.Schemas.Image(url: imageURL.absoluteString, alt: "Event artwork", credits: "Photo credit")
        model.event?.mediaCollections = MediaCollectionsContainer(
            collections: isShown ? ["header": [Media(eventImage: image, eventID: 10)]] : [:]
        )
    }

    private func makeBody() -> [ContentBlock] {
        [.text(RichText(plainText: String(repeating: "A long event description for the scroll test. ", count: 250)))]
    }

    private func snapshot(_ window: UIWindow, name: String) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: window.bounds.size, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        let attachment = XCTAttachment(image: image)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        return image
    }

    /// The row of the red marker line drawn into the blue fixture artwork. The artwork's
    /// progressive blur softens the line into a band at rest, so the marker is the row where red
    /// rises most above the rows 8 points above and below it (the fade to white at the bottom
    /// rises steadily and has no such peak).
    private func firstRedRow(_ image: UIImage, x: Int) throws -> Int? {
        let redOverBlue = try (0..<158).map { y -> Int in
            let color = try rgba(image, x: x, y: y)
            return Int(color[0]) - Int(color[2])
        }
        let peaks = (8..<150).map { y in (y: y, height: redOverBlue[y] - max(redOverBlue[y - 8], redOverBlue[y + 8])) }
        guard let marker = peaks.max(by: { $0.height < $1.height }), marker.height > 12 else { return nil }
        return marker.y
    }

    private func rgba(_ image: UIImage, x: Int, y: Int) throws -> [UInt8] {
        let source = try XCTUnwrap(image.cgImage)
        let pixel = try XCTUnwrap(source.cropping(to: CGRect(
            x: CGFloat(x) * image.scale, y: CGFloat(y) * image.scale, width: 1, height: 1
        )))
        var bytes = [UInt8](repeating: 0, count: 4)
        try bytes.withUnsafeMutableBytes { buffer in
            let context = try XCTUnwrap(CGContext(
                data: buffer.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
            ))
            context.draw(pixel, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        return bytes
    }

    private func mount(_ controller: UIViewController) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 600, height: 800))
        window.rootViewController = controller
        window.isHidden = false
        return window
    }

    private func makeContainer(_ child: UIViewController) -> UIViewController {
        let controller = UIViewController()
        controller.addChild(child)
        controller.view.addSubview(child.view)
        child.didMove(toParent: controller)
        return controller
    }

    private func settle(_ window: UIWindow) async {
        for _ in 0..<5 {
            window.layoutIfNeeded()
            try? await Task.sleep(for: .milliseconds(30))
        }
    }

    private func descendants(of view: UIView) -> [UIView] {
        view.subviews.flatMap { [$0] + descendants(of: $0) }
    }
}

extension EventDetailPresentationTests {
    func testTapsMarkAndUnmarkFavoriteAndKeepTheSameBarItem() async throws {
        let (controller, favorites) = try await makeFavoriteDetail()
        let button = try XCTUnwrap(controller.navigationItem.rightBarButtonItems?.first)
        await waitForFavorite(false, button: button, store: favorites)

        try tap(button)
        XCTAssertTrue(button.accessibilityTraits.contains(.selected))
        await waitForFavorite(true, button: button, store: favorites)

        try tap(button)
        XCTAssertFalse(button.accessibilityTraits.contains(.selected))
        await waitForFavorite(false, button: button, store: favorites)
        XCTAssertTrue(controller.navigationItem.rightBarButtonItems?.first === button)
        XCTAssertEqual(button.accessibilityIdentifier, "EventDetail.Favorite")
        XCTAssertFalse(try XCTUnwrap(button.accessibilityLabel).isEmpty)
    }

    func testButtonRestoresSavedFavoriteAndObservesExternalChanges() async throws {
        let (controller, favorites) = try await makeFavoriteDetail(isFavorite: true)
        let button = try XCTUnwrap(controller.navigationItem.rightBarButtonItems?.first)
        await waitForFavorite(true, button: button, store: favorites)

        try await favorites.deleteFavoriteEvent(eventID: 10)
        await waitForFavorite(false, button: button, store: favorites)

        try await favorites.createFavoriteEvent(eventID: 10)
        await waitForFavorite(true, button: button, store: favorites)
        XCTAssertTrue(controller.navigationItem.rightBarButtonItems?.first === button)
    }

    private func makeFavoriteDetail(
        isFavorite: Bool = false
    ) async throws -> (ModernEventDetailViewController, FavoriteEventsStore) {
        let queue = try DatabaseQueue()
        _ = try AppDatabase(queue)
        let store = EventStore(writer: queue, reader: queue)
        try await store.deleteAllAndInsert([Event(id: 10, name: "Favorite fixture").toRecord()])
        let repository = EventRepository(
            store: store, service: StaticEventService(events: .success([])), pageStore: nil
        )
        let favorites = FavoriteEventsStore(writer: queue, reader: queue)
        if isFavorite {
            try await favorites.createFavoriteEvent(eventID: 10)
        }
        Container.shared.eventRepository.register { repository }
        Container.shared.favoriteEventsStore.register { favorites }
        let controller = ModernEventDetailViewController(eventID: 10)
        controller.loadViewIfNeeded()
        return (controller, favorites)
    }

    private func tap(_ button: UIBarButtonItem) throws {
        let action = try XCTUnwrap(button.action)
        XCTAssertTrue(UIApplication.shared.sendAction(action, to: button.target, from: button, for: nil))
    }

    private func waitForFavorite(_ expected: Bool, button: UIBarButtonItem, store: FavoriteEventsStore) async {
        do {
            for _ in 0..<100 {
                let saved = try await store.isFavorite(eventID: 10)
                if saved == expected && button.accessibilityTraits.contains(.selected) == expected {
                    return
                }
                try await Task.sleep(for: .milliseconds(10))
            }
            XCTFail("The saved favorite and the button selection did not reach \(expected).")
        } catch {
            XCTFail("Could not read the favorite: \(error)")
        }
    }
}
