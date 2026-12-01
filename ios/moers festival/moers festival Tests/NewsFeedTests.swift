import UIKit
import XCTest
@testable import moers_festival

final class NewsFeedTests: XCTestCase {

    @MainActor
    func testRichTextRendersMarksListsAndUnknownNodes() {
        let document = RichText(type: "doc", content: [
            RichText(type: "heading", attrs: .init(level: 2), content: [RichText(type: "text", text: "Head")]),
            RichText(type: "paragraph", content: [
                RichText(type: "text", text: "bold", marks: [.init(type: "bold")]),
                RichText(type: "hardBreak"),
                RichText(type: "text", text: "link", marks: [.init(type: "link", attrs: .init(href: "https://example.com"))])
            ]),
            RichText(type: "orderedList", attrs: .init(start: 3), content: [
                RichText(type: "listItem", content: [RichText(type: "paragraph", content: [RichText(type: "text", text: "three")])])
            ]),
            RichText(type: "callout", content: [RichText(type: "paragraph", content: [RichText(type: "text", text: "kept")])])
        ])

        let text = RichTextRenderer(traits: UITraitCollection(preferredContentSizeCategory: .large)).attributedString(for: document)

        XCTAssertEqual(text.string, "Head\nbold\u{2028}link\n3.\tthree\nkept")
        let boldFont = text.attribute(.font, at: 5, effectiveRange: nil) as? UIFont
        XCTAssertEqual(boldFont?.fontDescriptor.symbolicTraits.contains(.traitBold), true)
        XCTAssertEqual(text.attribute(.link, at: 10, effectiveRange: nil) as? URL, URL(string: "https://example.com"))
    }

}
