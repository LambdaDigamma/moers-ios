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
        case done(pictures: Int)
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
            var pictures = 0
            if includesPictures {
                pictures = await prefetchPictures()
            }
            state = .done(pictures: pictures)
        } catch {
            logger.error("Downloading the program failed: \(error.localizedDescription)")
            state = .failed
        }
    }

    /// Loads every event picture into the image cache and returns how many were loaded.
    private func prefetchPictures() async -> Int {
        let urls = await contentStore.load().values.flatMap(\.imageURLs)
        return await withTaskGroup(of: Bool.self) { group in
            for url in urls {
                group.addTask { (try? await ImagePipeline.shared.image(for: url)) != nil }
            }
            var loaded = 0
            for await succeeded in group where succeeded {
                loaded += 1
            }
            return loaded
        }
    }

}

nonisolated extension EventContent {

    /// The event picture and the pictures in the body.
    var imageURLs: [URL] {
        let bodyImages: [URL] = body.flatMap { block -> [URL] in
            switch block {
                case .image(let image, _): [image.url]
                case .gallery(let images): images.map(\.url)
                case .video(let video, _): video.posterURL.map { [$0] } ?? []
                default: []
            }
        }
        return (image.map { [$0.url] } ?? []) + bodyImages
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
                    Label(EventPackageStrings.Download.downloadTimetable, systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                case .failed:
                    Label(String(localized: "Check your connection and try again."), systemImage: "wifi.exclamationmark")
                        .foregroundStyle(.secondary)
            }
        }
    }

}
