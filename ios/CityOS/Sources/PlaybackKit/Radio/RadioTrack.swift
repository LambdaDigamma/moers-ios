import Core
import Foundation

enum RadioTrack: Equatable {
    case live
    case episode(RadioEpisode, upNext: ArraySlice<RadioEpisode> = [])

    /// Keep the order the listener chose, even after search is closed or the list is released.
    var next: RadioTrack? {
        guard case .episode(_, let remaining) = self, let first = remaining.first else { return nil }
        return .episode(first, upNext: remaining.dropFirst())
    }

    static func == (lhs: RadioTrack, rhs: RadioTrack) -> Bool {
        switch (lhs, rhs) {
        case (.live, .live): true
        case (.episode(let a, _), .episode(let b, _)): a.id == b.id
        default: false
        }
    }

    var title: String {
        switch self {
        case .live: "Radio K.W."
        case .episode(let episode, _): episode.title
        }
    }

    var artwork: URL? {
        guard case .episode(let episode, _) = self else { return nil }
        return episode.artwork
    }

    var page: URL {
        switch self {
        case .live: URL(string: "https://www.radiokw.de/on-air/webradio/")!
        case .episode(let episode, _): episode.page ?? NRWisionArchive.page
        }
    }

    var source: String {
        self == .live ? String(localized: "Live radio", bundle: .module) : "NRWision"
    }
}
