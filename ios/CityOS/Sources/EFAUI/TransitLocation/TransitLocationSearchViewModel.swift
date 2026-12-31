import Core
import CoreLocation
import EFAAPI
import Foundation

@MainActor
public final class TransitLocationSearchViewModel {
    private let service: TransitService
    private let recentStore: RecentTransitLocations
    private let stopsOnly: Bool
    private var searchTask: Task<Void, Never>?
    private var historyTask: Task<Void, Never>?

    public var searchTerm = "" {
        didSet {
            guard oldValue != searchTerm else { return }
            searchTask?.cancel()
            searchingNearby = false
            state = searchActive ? .loading : .empty
            if searchActive { search(debounce: true) }
        }
    }

    private(set) var searchingNearby = false
    private(set) var state: DataState<[TransitLocation], Error> = .empty {
        didSet { onChange?() }
    }
    var onChange: (() -> Void)?
    public var searchActive: Bool { !query.isEmpty || searchingNearby }
    public var transitLocations: [TransitLocation] { state.value ?? [] }
    public private(set) var recentSearches: [TransitLocation] = []
    private var history: [TransitLocation] = []
    private var query: String { searchTerm.trimmingCharacters(in: .whitespacesAndNewlines) }

    public convenience init(service: TransitService) {
        self.init(service: service, stopsOnly: false)
    }

    init(service: TransitService, stopsOnly: Bool, recentStore: RecentTransitLocations = .shared) {
        self.service = service
        self.stopsOnly = stopsOnly
        self.recentStore = recentStore
    }

    func search(debounce: Bool = false) {
        let text = query
        guard !text.isEmpty else { return }
        searchTask?.cancel()
        if !debounce { state = .loading }
        let filter: ObjectFilter = stopsOnly ? .stops : .noFilter
        searchTask = Task { [weak self, service, stopsOnly] in
            do {
                if debounce { try await Task.sleep(for: .milliseconds(300)) }
                try Task.checkCancellation()
                let locations = try await service.findTransitLocation(for: text, filtering: filter)
                guard !Task.isCancelled, self?.query == text else { return }
                self?.state = .success(TransitStops.distinct(locations, stopsOnly: stopsOnly))
            } catch {
                guard !Task.isCancelled else { return }
                self?.state = .error(error)
            }
        }
    }

    func findNearby(using location: LocationService) {
        searchTask?.cancel()
        searchingNearby = true
        state = .loading
        searchTask = Task { [weak self, service] in
            do {
                if location.authorizationStatus == .notDetermined {
                    location.requestWhenInUseAuthorization()
                    for await status in location.authorizationStatuses where status != .notDetermined { break }
                }
                try Task.checkCancellation()
                guard [.authorizedAlways, .authorizedWhenInUse].contains(location.authorizationStatus) else {
                    throw CLError(.denied)
                }
                let updates = location.locations
                location.requestCurrentLocation()
                for try await position in updates where position.horizontalAccuracy >= 0 && abs(position.timestamp.timeIntervalSinceNow) < 120 {
                    try Task.checkCancellation()
                    let stops = try await service.findTransitLocation(
                        for: position.coordinate, filtering: .stops, maxNumberOfResults: 12
                    )
                    guard !Task.isCancelled else { return }
                    self?.state = .success(TransitStops.distinct(stops, stopsOnly: true))
                    return
                }
                throw CLError(.locationUnknown)
            } catch {
                guard !Task.isCancelled else { return }
                self?.state = .error(error)
            }
        }
    }

    func endNearbySearch() {
        searchTask?.cancel()
        searchingNearby = false
        state = .empty
    }

    public func loadRecentSearches() {
        historyTask?.cancel()
        historyTask = Task { [weak self, recentStore] in
            let history = await recentStore.read()
            guard !Task.isCancelled else { return }
            self?.setHistory(history)
        }
    }

    public func addNewRecentSearch(transitLocation: TransitLocation) {
        updateHistory([transitLocation] + history)
    }

    func removeRecentSearch(id: String) {
        updateHistory(history.filter { $0.transitID != id })
    }

    private func setHistory(_ locations: [TransitLocation]) {
        history = Array(TransitStops.distinct(locations).prefix(12))
        recentSearches = TransitStops.distinct(history, stopsOnly: stopsOnly)
        onChange?()
    }

    private func updateHistory(_ locations: [TransitLocation]) {
        historyTask?.cancel()
        setHistory(locations)
        historyTask = Task { [recentStore, history] in
            try? await recentStore.write(history)
        }
    }

    nonisolated deinit { searchTask?.cancel() }
}
