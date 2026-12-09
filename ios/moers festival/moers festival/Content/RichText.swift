//
//  RichText.swift
//  moers festival
//

import Foundation

/// A node of a ProseMirror document, as the TipTap editor in the backend stores it.
///
/// The type is a plain string, so a node or mark this version does not know still decodes.
/// The renderer shows the text of unknown nodes and ignores unknown marks.
nonisolated struct RichText: Codable, Equatable, Sendable {

    var type: String
    var text: String?
    var attrs: Attributes?
    var content: [RichText]?
    var marks: [Mark]?

    nonisolated struct Mark: Codable, Equatable, Sendable {
        var type: String
        var attrs: Attributes?
    }

    /// The attributes the renderer reads. Other attributes are ignored.
    nonisolated struct Attributes: Codable, Equatable, Sendable {
        /// Heading level, 1 to 6.
        var level: Int?
        /// First number of an ordered list.
        var start: Int?
        /// Target of a link mark.
        var href: String?
    }

    /// A document with one paragraph per line of plain text.
    init(plainText: String) {
        let paragraphs = plainText
            .split(whereSeparator: \.isNewline)
            .map { RichText(type: "paragraph", content: [RichText(type: "text", text: String($0))]) }
        self.init(type: "doc", content: paragraphs)
    }

    init(type: String, text: String? = nil, attrs: Attributes? = nil, content: [RichText]? = nil, marks: [Mark]? = nil) {
        self.type = type
        self.text = text
        self.attrs = attrs
        self.content = content
        self.marks = marks
    }

    /// The text of the node and its children, without formatting.
    var plainText: String {
        if let text { return text }
        return (content ?? []).map(\.plainText).joined(separator: type == "doc" ? "\n" : "")
    }

    var isEmpty: Bool {
        plainText.allSatisfy(\.isWhitespace)
    }

}
