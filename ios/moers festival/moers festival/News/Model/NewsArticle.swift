//
//  NewsArticle.swift
//  moers festival
//

import Foundation

/// A news item with its body: an ordered list of typed blocks.
nonisolated struct NewsArticle: Equatable, Sendable {

    var item: NewsItem
    var blocks: [ContentBlock]

    init(item: NewsItem, blocks: [ContentBlock] = []) {
        self.item = item
        self.blocks = blocks
    }

}
