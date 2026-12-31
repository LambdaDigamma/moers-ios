import Combine
import Foundation

@MainActor
public final class BroadcastListViewModel {
    public private(set) var broadcasts: [RadioBroadcast] = []
    public private(set) var currentBroadcast: RadioBroadcast?
    public private(set) var upcomingBroadcasts: [RadioBroadcast] = []
    public private(set) var isLoading = false
    public private(set) var loadFailed = false
    public var onChange: (() -> Void)?

    public var viewModels: [RadioBroadcastViewModel] { upcomingBroadcasts.map { $0.toViewModel() } }

    private let service: RadioServiceProtocol
    private var subscription: AnyCancellable?

    public init(service: RadioServiceProtocol) {
        self.service = service
    }

    public func load() {
        subscription?.cancel()
        isLoading = true
        loadFailed = false
        onChange?()
        subscription = service.load()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                guard let self else { return }
                if case .failure = completion { loadFailed = true }
                isLoading = false
                updateTime()
            } receiveValue: { [weak self] broadcasts in
                var seen = Set<RadioBroadcast.ID>()
                self?.broadcasts = broadcasts.filter { seen.insert($0.id).inserted }
                    .sorted { ($0.startsAt ?? .distantFuture) < ($1.startsAt ?? .distantFuture) }
                self?.updateTime()
            }
    }

    /// The API includes the entire current day, including programmes that have ended.
    public func updateTime(_ now: Date = .now) {
        currentBroadcast = broadcasts.first { $0.isAiring(at: now) }
        upcomingBroadcasts = broadcasts.filter { ($0.startsAt ?? .distantFuture) > now }
        onChange?()
    }

    public var nextChange: Date? {
        [currentBroadcast?.endsAt, upcomingBroadcasts.first?.startsAt].compactMap { $0 }.min()
    }

    nonisolated deinit {}
}

public extension RadioBroadcast {
    func isAiring(at date: Date) -> Bool {
        guard let startsAt, let endsAt else { return false }
        return startsAt <= date && date < endsAt
    }
}
