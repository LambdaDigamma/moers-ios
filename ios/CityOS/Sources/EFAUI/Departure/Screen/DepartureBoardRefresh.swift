import UIKit

/// Refresh the visible screen's boards independently. One unavailable stop must not delay the rest.
final class DepartureBoardRefresh {
    private var task: Task<Void, Never>?

    func start(_ boards: [StopDepartureViewModel], didUpdate: @escaping (Bool) -> Void) {
        stop()
        guard !boards.isEmpty else { return didUpdate(true) }
        task = Task {
            while !Task.isCancelled {
                await withTaskGroup(of: Void.self) { group in
                    for board in boards {
                        group.addTask { await board.refresh() }
                    }
                    var remaining = boards.count
                    for await _ in group where !Task.isCancelled {
                        remaining -= 1
                        didUpdate(remaining == 0)
                    }
                }
                try? await Task.sleep(for: .seconds(45))
                guard UIApplication.shared.applicationState == .active else { return }
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
    }

    nonisolated deinit { task?.cancel() }
}
