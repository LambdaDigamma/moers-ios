//
//  EventContent.swift
//  moers festival
//

import Events
import Foundation
import MediaLibraryKit
import OSLog

/// The part of a festival event that the shared `Event` type has no place for: its body. The
/// picture travels with the event itself (`Event.headerMedia`).
nonisolated struct EventContent: Codable, Equatable, Sendable {

    var body: [ContentBlock]

}

nonisolated extension ContentImage {

    /// The picture of an event as the event store keeps it.
    init?(_ media: Media) {
        guard let url = media.fullURL.flatMap(URL.init(string:)) else { return nil }
        self.init(url: url, width: media.responsiveWidth, height: media.responsiveHeight, alt: media.alt, credits: media.credits)
    }

}
