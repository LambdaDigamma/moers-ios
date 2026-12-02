#if !os(tvOS)
//
//  EventsFrameworkConfiguration.swift
//  moers festival
//
//  Created by Lennart Fischer on 06.01.21.
//  Copyright © 2021 CodeForNiederrhein. All rights reserved.
//

import UIKit
import AppScaffold
import ModernNetworking
import Core
@preconcurrency import Events
@preconcurrency import FactoryKit

class EventsFrameworkConfiguration: BootstrappingProcedureStep {
    
    func execute(with application: UIApplication) {
        
        let database = Container.shared.appDatabase.resolve()
        
        self.setupPlaces()
        self.setupEvents()
        
        let dbWriter = database.dbWriter
        let dbReader = database.reader
        Container.shared.favoriteEventsStore.scope(.singleton).register {
            FavoriteEventsStore(writer: dbWriter, reader: dbReader)
        }
        Container.shared.widgetFavoritesSyncBridge().start()
        
    }
    
    private func setupPlaces() {
        
        Container.shared.placeRepository.scope(.cached).register {
            let database = Container.shared.appDatabase.resolve()
            
            return PlaceRepository(
                store: PlaceStore(writer: database.dbWriter, reader: database.reader),
                service: Container.shared.programService()
            )
        }
        
    }
    
    private func setupEvents() {
        
        EventPackageConfiguration.eventActiveMinuteThreshold = .init(value: 30, unit: .minutes)
        
        Container.shared.eventRepository.scope(.cached).register {
            let database = Container.shared.appDatabase.resolve()

            return EventRepository(
                store: EventStore(writer: database.dbWriter, reader: database.reader),
                service: Container.shared.programService(),
                placeStore: Container.shared.placeRepository().store,
                pageStore: nil
            )
        }
        
    }
    
    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}

#endif
