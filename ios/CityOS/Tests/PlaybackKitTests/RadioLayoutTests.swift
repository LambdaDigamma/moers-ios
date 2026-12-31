#if os(iOS)
import Core
import UIKit
import XCTest
@testable import PlaybackKit

@MainActor
final class RadioLayoutTests: XCTestCase {
    func testRecordingTitleReflowsAndPlayActionIsRemovedOnReuse() async throws {
        let episode = RadioEpisode(
            id: "local", title: "Weihnachtsmarkt in der Moerser Altstadt", summary: nil,
            published: .now, duration: 3_120, artwork: nil, page: nil, audio: URL.temporaryDirectory
        )
        let controller = UIViewController()
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 375, height: 812))
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }
        let cell = RadioShowCell(frame: CGRect(x: 0, y: 0, width: 343, height: 92))
        controller.view.addSubview(cell)
        var plays = 0
        cell.configure(episode, status: nil) { plays += 1 }
        XCTAssertEqual(cell.accessibilityCustomActions?.count, 1)
        XCTAssertTrue(cell.accessibilityLabel?.contains(episode.title) == true)

        for size in [UIContentSizeCategory.large, .accessibilityExtraLarge, .large] {
            controller.traitOverrides.preferredContentSizeCategory = size
            controller.view.layoutIfNeeded()
            for width: CGFloat in [288, 370, 580] {
                let attributes = UICollectionViewLayoutAttributes(forCellWith: IndexPath(item: 0, section: 0))
                attributes.size = CGSize(width: width, height: 90)
                cell.bounds.size = cell.preferredLayoutAttributesFitting(attributes).size
                cell.layoutIfNeeded()
                let labels = descendants(of: cell.contentView).compactMap { $0 as? UILabel }
                let title = try XCTUnwrap(labels.first { $0.text == episode.title })
                let art = try XCTUnwrap(descendants(of: cell).compactMap { $0 as? RadioArtwork }.first)
                let titleFrame = title.convert(title.bounds, to: cell)
                let imageFrame = art.convert(art.bounds, to: cell)
                XCTAssertFalse(titleFrame.intersects(imageFrame))
                XCTAssertTrue(cell.bounds.insetBy(dx: -1, dy: -1).contains(titleFrame))
                if size.isAccessibilityCategory {
                    XCTAssertGreaterThanOrEqual(titleFrame.minY, imageFrame.maxY)
                } else {
                    XCTAssertGreaterThanOrEqual(titleFrame.minX, imageFrame.maxX)
                }
            }
        }

        let button = try XCTUnwrap(descendants(of: cell).first { $0.accessibilityIdentifier == "radio.episode.play" } as? UIButton)
        button.sendActions(for: .touchUpInside)
        XCTAssertEqual(plays, 1)
        cell.prepareForReuse()
        cell.configure(RadioBroadcast(id: 1, uid: "1", title: "Next broadcast"))
        XCTAssertNil(cell.accessibilityCustomActions)
        button.sendActions(for: .touchUpInside)
        XCTAssertEqual(plays, 1)
    }

    func testTimeCodesFitOnOneLineInThePlayerSheet() async throws {
        let episode = RadioEpisode(
            id: "local", title: "Test", summary: nil,
            published: nil, duration: 3_304, artwork: nil, page: nil, audio: URL.temporaryDirectory
        )
        let controls = RadioTransportView(track: .episode(episode), player: RadioPlayer())
        let labels = descendants(of: controls).compactMap { $0 as? UILabel }
        let elapsed = try XCTUnwrap(labels.first { $0.text == RadioFormat.clock(0) })
        let remaining = try XCTUnwrap(labels.first { $0.text == "−" + RadioFormat.clock(3_304) })
        for width: CGFloat in [272, 354, 550] {
            let size = controls.systemLayoutSizeFitting(
                CGSize(width: width, height: 0), withHorizontalFittingPriority: .required,
                verticalFittingPriority: .fittingSizeLevel
            )
            controls.frame = CGRect(origin: .zero, size: size)
            controls.layoutIfNeeded()
            for label in [elapsed, remaining] {
                let singleLine = label.sizeThatFits(CGSize(width: 500, height: 100))
                XCTAssertGreaterThanOrEqual(label.bounds.width + 1, singleLine.width)
                XCTAssertLessThanOrEqual(label.bounds.height, singleLine.height + 1)
            }
        }
    }

    private func descendants(of view: UIView) -> [UIView] {
        view.subviews.flatMap { [$0] + descendants(of: $0) }
    }
}
#endif
