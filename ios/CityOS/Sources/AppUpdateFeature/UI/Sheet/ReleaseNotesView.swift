//
//  ReleaseNotesView.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

/// Release notes written in markdown, with list items indented after their bullet or number.
/// Font and colour come from the environment.
///
/// Foundation parses the markdown, but `Text` draws only its inline styles: headings, paragraphs and lists are
/// left as presentation intents, so each block gets a view of its own here.
struct ReleaseNotesView: View {
    private let blocks: [(kinds: [PresentationIntent.Kind], text: AttributedString)]

    init(_ releaseNotes: String) {
        let options = AttributedString.MarkdownParsingOptions(
            interpretedSyntax: .full,
            failurePolicy: .returnPartiallyParsedIfPossible
        )
        var notes = (try? AttributedString(markdown: releaseNotes, options: options)) ?? AttributedString(releaseNotes)

        // Release notes are often plain text, one change per line. Markdown reads a single line break as a
        // space, which would run those lines together.
        while let softBreak = notes.runs.first(where: { $0.inlinePresentationIntent?.contains(.softBreak) == true }) {
            var lineBreak = AttributedString("\n", attributes: softBreak.attributes)
            lineBreak.inlinePresentationIntent = nil
            notes.replaceSubrange(softBreak.range, with: lineBreak)
        }

        blocks = notes.runs[\.presentationIntent]
            .map { intent, range in (intent?.components.map(\.kind) ?? [], AttributedString(notes[range])) }
            .filter { $0.text.characters.contains { $0.isWhitespace == false } }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(blocks.indices, id: \.self) { index in
                let block = blocks[index]
                if let marker = Self.listMarker(in: block.kinds) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(marker)
                            .monospacedDigit()
                        Text(block.text)
                    }
                } else if block.kinds.contains(where: Self.isHeading) {
                    Text(block.text)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                        .padding(.top, index == 0 ? 0 : 4)
                } else {
                    Text(block.text)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// "•" for a bullet, the number with its dot, such as "2.", for a numbered item, or `nil` outside a list.
    /// `kinds` run from the innermost block outwards, so the first list is the item's own.
    private static func listMarker(in kinds: [PresentationIntent.Kind]) -> String? {
        for kind in kinds {
            if case .listItem(let ordinal) = kind {
                let list = kinds.first { $0 == .orderedList || $0 == .unorderedList }
                return list == .orderedList ? "\(ordinal)." : "•"
            }
        }
        return nil
    }

    private static func isHeading(_ kind: PresentationIntent.Kind) -> Bool {
        if case .header = kind { true } else { false }
    }
}

#Preview {
    ReleaseNotesView("""
        ## New
        - A **new look** for the update prompt, with the release notes of the new version.
        - The programme loads faster on slow connections.

        1. Numbered items keep their numbers.

        Plain lines
        keep their line breaks.
        """)
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .padding()
}
