//
//  ProgramDownloadScreen.swift
//  moers festival
//

import Events
import FactoryKit
import Nuke
import OSLog
import SwiftUI

/// Loads the whole program for use without a connection: events, venues and bodies come with
/// one program refresh; the pictures are optional.
@MainActor
@Observable
final class ProgramDownloadViewModel {

    enum State: Equatable {
        case idle
        case loading
        case done
        case failed
    }

    var includesPictures = false
    private(set) var state = State.idle

    @ObservationIgnored private let repository: EventRepository
    @ObservationIgnored private let contentStore: EventContentStore
    @ObservationIgnored private let logger = Logger(subsystem: "de.okfn.niederrhein.moers-festival", category: "Download")

    init(repository: EventRepository = Container.shared.eventRepository(), contentStore: EventContentStore = Container.shared.eventContentStore()) {
        self.repository = repository
        self.contentStore = contentStore
    }

    func download() async {
        state = .loading
        do {
            try await repository.refreshEvents()
            if includesPictures {
                await prefetchPictures()
            }
            state = .done
        } catch {
            logger.error("Downloading the program failed: \(error.localizedDescription)")
            state = .failed
        }
    }

    /// Loads every event picture and every picture in the event bodies into the image cache.
    /// A picture that fails to load is simply loaded again when it is shown.
    private func prefetchPictures() async {
        var urls = await contentStore.allContent().values.flatMap(\.imageURLs)
        do {
            for try await events in repository.events().values {
                urls += events.compactMap { $0.headerMedia?.fullURL.flatMap(URL.init(string:)) }
                break
            }
        } catch {
            logger.error("Reading the stored events failed: \(error.localizedDescription)")
        }
        await withTaskGroup(of: Void.self) { group in
            for url in Set(urls) {
                group.addTask { _ = try? await ImagePipeline.shared.image(for: url) }
            }
        }
    }

}

nonisolated extension EventContent {

    /// The pictures in the body.
    var imageURLs: [URL] {
        body.flatMap { block -> [URL] in
            switch block {
                case .image(let image, _): [image.url]
                case .gallery(let images): images.map(\.url)
                case .video(let video, _): video.posterURL.map { [$0] } ?? []
                default: []
            }
        }
    }

}

struct ProgramDownloadScreen: View {

    @State private var model = ProgramDownloadViewModel()

    var body: some View {
        List {
            SwiftUI.Section {
                Toggle(EventPackageStrings.Download.media, isOn: $model.includesPictures)
                Button(EventPackageStrings.Download.downloadTimetable) {
                    Task { await model.download() }
                }
                .disabled(model.state == .loading)
            } header: {
                Text(EventPackageStrings.Download.downloadHeader)
            } footer: {
                Text(EventPackageStrings.Download.downloadFooter)
            }
            switch model.state {
                case .idle:
                    EmptyView()
                case .loading:
                    ProgressView()
                case .done:
                    Label(String(localized: "Program downloaded"), systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                case .failed:
                    Label(String(localized: "Check your connection and try again."), systemImage: "wifi.exclamationmark")
                        .foregroundStyle(.secondary)
            }
        }
    }

}
