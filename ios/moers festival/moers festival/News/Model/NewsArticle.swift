//
//  NewsArticle.swift
//  moers festival
//

import Foundation

/// A news item with its body: an ordered list of typed blocks.
nonisolated struct NewsArticle: Equatable, Sendable {

    var item: NewsItem
    var blocks: [NewsBlock]

    init(item: NewsItem, blocks: [NewsBlock] = []) {
        self.item = item
        self.blocks = blocks
    }

}

/// One part of an article body.
///
/// Text between media is one block holding a ProseMirror document. Media are blocks of their
/// own, so the server resolves files and sizes and each block maps to one cell.
nonisolated enum NewsBlock: Equatable, Sendable {

    case text(RichText)
    case image(NewsImage, caption: String?)
    case gallery([NewsImage])
    case video(NewsVideo, caption: String?)
    case quote(text: String, source: String?)
    case link(NewsLink)

}
