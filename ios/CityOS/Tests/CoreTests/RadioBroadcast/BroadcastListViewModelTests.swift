import Foundation
import XCTest
@testable import Core

nonisolated final class BroadcastListViewModelTests: XCTestCase {

    @MainActor
    func testLoadAppliesBroadcastsPublishedFromBackgroundQueue() async throws {
        let broadcast = RadioBroadcast(
            id: 1,
            uid: "background-broadcast",
            title: "Bürgerfunk Moers"
        )
        let viewModel = BroadcastListViewModel(
            service: BackgroundRadioService(broadcasts: [broadcast])
        )

        viewModel.load()

        try await waitUntil {
            viewModel.broadcasts.count == 1
        }

        XCTAssertEqual(viewModel.upcomingBroadcasts.map(\.id), [broadcast.id])
        XCTAssertEqual(viewModel.broadcasts.map(\.id), [broadcast.id])
        XCTAssertEqual(viewModel.viewModels.map(\.title), [broadcast.title])
    }

    @MainActor
    func testScheduleChangesAtStartAndEndWithoutReloading() async throws {
        let start = Date(timeIntervalSince1970: 1_798_743_840)
        let end = start.addingTimeInterval(52 * 60)
        let first = RadioBroadcast(id: 1, uid: "1", title: "Moers", startsAt: start, endsAt: end)
        let second = RadioBroadcast(id: 2, uid: "2", title: "Wesel", startsAt: end, endsAt: end.addingTimeInterval(60))
        let unknown = RadioBroadcast(id: 3, uid: "3", title: "Undated")
        let schedule = BroadcastListViewModel(service: StaticRadioService(broadcasts: [unknown, second, first, first]))
        schedule.load()
        try await waitUntil { !schedule.isLoading }

        schedule.updateTime(start.addingTimeInterval(-1))
        XCTAssertNil(schedule.currentBroadcast)
        XCTAssertEqual(schedule.upcomingBroadcasts.map(\.id), [1, 2, 3])
        XCTAssertEqual(schedule.nextChange, start)

        schedule.updateTime(start)
        XCTAssertEqual(schedule.currentBroadcast?.id, 1)
        XCTAssertEqual(schedule.upcomingBroadcasts.map(\.id), [2, 3])
        XCTAssertEqual(schedule.nextChange, end)

        schedule.updateTime(end)
        XCTAssertEqual(schedule.currentBroadcast?.id, 2)
        XCTAssertEqual(schedule.upcomingBroadcasts.map(\.id), [3])
        schedule.updateTime(end.addingTimeInterval(60))
        XCTAssertNil(schedule.currentBroadcast)
        XCTAssertNil(schedule.nextChange)
    }

    @MainActor
    private func waitUntil(
        timeout: Duration = .seconds(1),
        predicate: @MainActor @escaping () -> Bool
    ) async throws {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: timeout)

        while clock.now < deadline {
            if predicate() {
                return
            }

            try await Task.sleep(for: .milliseconds(10))
        }

        XCTFail("Timed out waiting for condition.")
    }

}
