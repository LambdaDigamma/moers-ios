//
//  EventDetailViewModel.swift
//  moers festival
//

import Combine
import Core
import Events
import FactoryKit
import Foundation
import Observation
import OSLog

/// An event of the program: the event and its venue from the event store, its picture and
/// body from the event content store. Both are filled by program refreshes.
@Observable
public class EventDetailViewModel: StandardViewModel {

    private let logger = Logger(.coreAppLifecycle)

    public var eventID: Event.ID?
    var event: Event?
    var location: Place?
    var content: EventContent?

    @ObservationIgnored private let repository: EventRepository
    @ObservationIgnored private let contentStore: EventContentStore

    public init(eventID: Event.ID?) {
        self.eventID = eventID
        self.repository = Container.shared.eventRepository()
        self.contentStore = Container.shared.eventContentStore()
        super.init()
        self.observeEvent()
    }

    var image: ContentImage? {
        content?.image
    }

    /// Shows the stored content, then refreshes the event when it is not stored yet (e.g. opened
    /// from a link before the program loaded).
    public func reload() {
        guard let eventID else { return }

        Task { [weak self, repository, contentStore] in
            let stored = await contentStore.content(of: eventID)
            self?.content = stored
            guard stored == nil else { return }
            do {
                try await repository.refreshEvent(for: eventID)
                self?.content = await contentStore.content(of: eventID)
            } catch {
                self?.logger.error("Loading event \(eventID) failed: \(error.localizedDescription)")
            }
        }
    }

    private func observeEvent() {
        guard let eventID else { return }
        repository.eventDetail(id: eventID)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                if case .failure(let error) = completion {
                    self?.logger.error("Observing event \(eventID) failed: \(error.localizedDescription)")
                }
            } receiveValue: { [weak self] event in
                self?.event = event
                self?.location = event?.place
            }
            .store(in: &cancellables)
    }

    public func cancel() {
        cancellables.forEach { $0.cancel() }
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
