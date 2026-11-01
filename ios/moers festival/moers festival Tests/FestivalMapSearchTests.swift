import Events
import MapKit
import UIKit
import XCTest
@testable import moers_festival

@MainActor
final class FestivalMapSearchTests: XCTestCase {
    func testSearchCombinesCategoryWithAddressAndBoothDescription() async throws {
        let drawer = NewMapDrawerViewController()
        drawer.loadViewIfNeeded()
        drawer.updatePlaces([Place.stub(withID: 1)])
        let food = try booth(id: "00000000-0000-0000-0000-000000000001", name: "Café", description: "Fresh waffles", food: 1)
        let crafts = try booth(id: "00000000-0000-0000-0000-000000000002", name: "Records", description: "Vinyl", food: 0)
        drawer.updateBooths([food, crafts])
        XCTAssertEqual(drawer.dataSource.snapshot().numberOfItems, 3)

        search("Filderstraße", in: drawer)
        XCTAssertEqual(drawer.dataSource.snapshot().itemIdentifiers, [.venue(1)])
        search("  waffles  ", in: drawer)
        XCTAssertEqual(drawer.dataSource.snapshot().itemIdentifiers, [.booth(food.identifier)])
        drawer.selectFilter(.venues)
        XCTAssertEqual(drawer.dataSource.snapshot().numberOfItems, 0)
        search("", in: drawer)
        XCTAssertEqual(drawer.dataSource.snapshot().itemIdentifiers, [.venue(1)])
        drawer.selectFilter(.food)
        XCTAssertEqual(drawer.dataSource.snapshot().itemIdentifiers, [.booth(food.identifier)])
        drawer.selectFilter(.booths)
        XCTAssertEqual(drawer.dataSource.snapshot().numberOfItems, 2)
        drawer.selectFilter(.all)
        XCTAssertEqual(drawer.dataSource.snapshot().numberOfItems, 3)
    }

    func testContentUpdateKeepsBoothIdentityAndRefreshesVisibleText() async throws {
        let drawer = NewMapDrawerViewController()
        drawer.loadViewIfNeeded()
        let id = "00000000-0000-0000-0000-000000000001"
        drawer.updateBooths([try booth(id: id, name: "Old name", description: "Coffee", food: 1)])
        let before = drawer.dataSource.snapshot().itemIdentifiers
        drawer.updateBooths([try booth(id: id, name: "New name", description: "Coffee", food: 1)])
        XCTAssertEqual(drawer.dataSource.snapshot().itemIdentifiers, before)
        search("New name", in: drawer)
        XCTAssertEqual(drawer.dataSource.snapshot().itemIdentifiers, before)
        search("Old name", in: drawer)
        XCTAssertEqual(drawer.dataSource.snapshot().numberOfItems, 0)
    }

    func testSearchAndListRemainUsableAtLargestTextSize() async throws {
        let drawer = NewMapDrawerViewController()
        drawer.loadViewIfNeeded()
        drawer.updatePlaces([Place.stub(withID: 1)])
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 320, height: 600)
        window.rootViewController = UINavigationController(rootViewController: drawer)
        window.isHidden = false
        defer { window.isHidden = true }
        drawer.view.layoutIfNeeded()
        let standardHeight = drawer.compactSheetHeight
        window.rootViewController?.traitOverrides.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge
        try await Task.sleep(for: .milliseconds(40))
        drawer.view.layoutIfNeeded()
        XCTAssertNil(drawer.navigationItem.title)
        XCTAssertNil(drawer.navigationItem.titleView)
        XCTAssertTrue(drawer.searchBar.isDescendant(of: drawer.view))
        XCTAssertEqual(drawer.navigationController?.isNavigationBarHidden, true)
        XCTAssertNil(drawer.navigationItem.searchController)
        XCTAssertNil(drawer.navigationItem.rightBarButtonItem)
        XCTAssertGreaterThan(drawer.compactSheetHeight, standardHeight)
        drawer.selectFilter(.venues)
        XCTAssertEqual(drawer.selectedFilter, .venues)
        let collection = try XCTUnwrap(drawer.view.subviews.compactMap { $0 as? UICollectionView }.first)
        collection.layoutIfNeeded()
        XCTAssertGreaterThan(collection.bounds.height, 0)
        XCTAssertFalse(drawer.searchField.hasAmbiguousLayout)
        let firstRow = try XCTUnwrap(collection.visibleCells.first)
        XCTAssertTrue(firstRow.accessibilityTraits.contains(.button))
        XCTAssertFalse(firstRow.contentView.hasAmbiguousLayout)
    }

    private func search(_ query: String, in drawer: NewMapDrawerViewController) {
        drawer.searchField.text = query
        drawer.searchField.sendActions(for: .editingChanged)
    }

    private func booth(id: String, name: String, description: String, food: Int) throws -> DorfFeature {
        let object: [String: Any] = [
            "type": "Feature", "id": id,
            "properties": ["name": name, "desc": description, "food": food],
            "geometry": ["type": "Point", "coordinates": [6.625, 51.45]]
        ]
        let data = try JSONSerialization.data(withJSONObject: object)
        let feature = try XCTUnwrap(MKGeoJSONDecoder().decode(data).first as? MKGeoJSONFeature)
        return try DorfFeature(feature: feature)
    }
}
