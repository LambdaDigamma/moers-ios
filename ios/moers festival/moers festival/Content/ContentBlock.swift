//
//  ContentBlock.swift
//  moers festival
//

import Foundation

/// One part of a body: of a news article or an event.
///
/// Text between media is one block holding a ProseMirror document. Media are blocks of their
/// own, so the server resolves files and sizes and each block maps to one cell. The Codable
/// form is the copy kept on disk.
nonisolated enum ContentBlock: Codable, Equatable, Sendable {

    case text(RichText)
    case image(ContentImage, caption: String?)
    case gallery([ContentImage])
    case video(ContentVideo, caption: String?)
    case quote(text: String, source: String?)
    case link(ContentLink)

}

nonisolated struct ContentImage: Codable, Equatable, Sendable {

    var url: URL
    var width: Int?
    var height: Int?
    var alt: String?
    /// Who took or owns the picture.
    var credits: String?

    /// Width divided by height, when the server knows the size.
    var aspectRatio: CGFloat? {
        guard let width, let height, width > 0, height > 0 else { return nil }
        return CGFloat(width) / CGFloat(height)
    }

}

nonisolated struct ContentVideo: Codable, Equatable, Sendable {

    /// An HLS playlist or a video file the system player can open.
    var url: URL
    var posterURL: URL?
    var width: Int?
    var height: Int?
    var duration: TimeInterval?

    enum CodingKeys: String, CodingKey {
        case url, width, height, duration
        case posterURL = "poster_url"
    }

    var aspectRatio: CGFloat? {
        guard let width, let height, width > 0, height > 0 else { return nil }
        return CGFloat(width) / CGFloat(height)
    }

}

nonisolated struct ContentLink: Codable, Equatable, Sendable {

    var title: String
    var url: URL

}
