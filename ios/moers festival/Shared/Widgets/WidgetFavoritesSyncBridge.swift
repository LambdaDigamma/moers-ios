#if canImport(WidgetKit)
//
//  WidgetFavoritesSyncBridge.swift
//  moers festival
//
//  Created by Codex on 05.04.26.
//

import Foundation
import Combine
import FactoryKit
import Events
import WidgetKit

extension Container {

    var widgetFavoritesSyncBridge: Factory<WidgetFavoritesSyncBridge> {
        self {
            MainActor.assumeIsolated {
                WidgetFavoritesSyncBridge(
                    favoriteEventsStore: self.favoriteEventsStore()
                )
            }
        }
        .singleton
    }

}

@MainActor
final class WidgetFavoritesSyncBridge {

    private let favoriteEventsStore: FavoriteEventsStore?
    private let sharedDefaults = FestivalAppGroup.defaults
    private var cancellables = Set<AnyCancellable>()
    private var hasStarted = false

    init(favoriteEventsStore: FavoriteEventsStore?) {
        self.favoriteEventsStore = favoriteEventsStore
    }

    func start() {
        guard !hasStarted, let favoriteEventsStore else {
            return
        }

        hasStarted = true

        favoriteEventsStore.observeFavoriteEvents()
            .map { favoriteEvents in
                favoriteEvents
                    .compactMap(\.event.id)
                    .map(Int.init)
                    .sorted()
            }
            .replaceError(with: [])
            .sink { [weak self] favoriteIDs in
                self?.sharedDefaults?.set(favoriteIDs, forKey: FestivalAppGroup.favoriteEventIDsKey)
                WidgetCenter.shared.reloadTimelines(ofKind: WidgetKind.upcoming.rawValue)
                WidgetCenter.shared.reloadTimelines(ofKind: WidgetKind.favorites.rawValue)
            }
            .store(in: &cancellables)
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}

#endif
