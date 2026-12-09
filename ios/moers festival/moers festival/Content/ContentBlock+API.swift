//
//  ContentBlock+API.swift
//  moers festival
//

import FestivalAPI
import Foundation

nonisolated extension ContentImage {

    init?(_ image: Components.Schemas.Image) {
        guard let url = URL(string: image.url) else { return nil }
        self.init(url: url, width: image.width, height: image.height, alt: image.alt, credits: image.credits)
    }

}

nonisolated extension ContentVideo {

    init?(_ video: Components.Schemas.Video) {
        guard let url = URL(string: video.url) else { return nil }
        self.init(url: url, posterURL: video.posterUrl.flatMap(URL.init(string:)), width: video.width, height: video.height, duration: video.duration)
    }

}

nonisolated extension ContentLink {

    init?(_ link: Components.Schemas.Link) {
        guard let url = URL(string: link.url) else { return nil }
        self.init(title: link.title, url: url)
    }

}

nonisolated extension ContentBlock {

    /// Nil for a media block whose address is not a valid URL.
    init?(_ block: Components.Schemas.ContentBlock) {
        switch block {
            case .text(let text):
                self = .text(RichText(text.text))
            case .image(let image):
                guard let picture = ContentImage(image.image) else { return nil }
                self = .image(picture, caption: image.caption)
            case .gallery(let gallery):
                self = .gallery(gallery.images.compactMap(ContentImage.init))
            case .video(let video):
                guard let clip = ContentVideo(video.video) else { return nil }
                self = .video(clip, caption: video.caption)
            case .quote(let quote):
                self = .quote(text: quote.text, source: quote.source)
            case .link(let link):
                guard let url = URL(string: link.url) else { return nil }
                self = .link(ContentLink(title: link.title, url: url))
        }
    }

}

nonisolated extension RichText {

    init(_ node: Components.Schemas.RichTextNode) {
        self.init(
            type: node._type,
            text: node.text,
            attrs: node.attrs.map { Attributes(level: $0.level, start: $0.start, href: $0.href) },
            content: node.content?.map(RichText.init),
            marks: node.marks?.map { Mark(type: $0._type, attrs: $0.attrs.map { Attributes(href: $0.href) }) }
        )
    }

}
