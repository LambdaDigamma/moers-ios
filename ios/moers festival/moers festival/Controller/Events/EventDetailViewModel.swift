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

/// An event of the program: the event, its venue and picture from the event store, its body
/// from the event content store. Program refreshes fill both; an event whose body was never
/// stored (opened from a push or a link before the first refresh) is loaded once.
@Observable
public class EventDetailViewModel: StandardViewModel {

    private let logger = Logger(.coreAppLifecycle)

    public var eventID: Event.ID?
    var event: Event?
    var location: Place?
    var content: EventContent?

    @ObservationIgnored private let repository: EventRepository
    @ObservationIgnored private let contentStore: EventContentStore
    @ObservationIgnored private var hasRequestedEvent = false

    public init(eventID: Event.ID?) {
        self.eventID = eventID
        self.repository = Container.shared.eventRepository()
        self.contentStore = Container.shared.eventContentStore()
        super.init()
        self.observeEvent()
    }

    var image: ContentImage? {
        event?.headerMedia.flatMap(ContentImage.init)
    }

    public func reload() {
        guard let eventID else { return }
        Task { [weak self, contentStore] in
            let content = await contentStore.content(of: eventID)
            guard let self else { return }
            self.content = content
            if content == nil { loadEvent(eventID) }
        }
    }

    /// Loads the event with its body from the server once; the event store and the content
    /// store then update the detail. After a failure the next reload (opening the detail
    /// again) tries again.
    private func loadEvent(_ eventID: Event.ID) {
        guard !hasRequestedEvent else { return }
        hasRequestedEvent = true
        Task { [weak self, repository, contentStore, logger] in
            do {
                try await repository.refreshEvent(for: eventID)
                let content = await contentStore.content(of: eventID)
                self?.content = content
            } catch {
                logger.error("Loading event \(eventID) failed: \(error.localizedDescription)")
                self?.hasRequestedEvent = false
            }
        }
    }

    /// Follows the event in the store and reads the content again when the event changes. A
    /// change to the body alone shows the next time the detail opens.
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
                self?.reload()
            }
            .store(in: &cancellables)
    }

    public func cancel() {
        cancellables.forEach { $0.cancel() }
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
