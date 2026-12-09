//
//  RichTextRenderer.swift
//  moers festival
//

import UIKit

/// Turns a ProseMirror document into an attributed string for a text view.
///
/// Fonts come from the text styles of the given traits, so the string is built again when the
/// text size changes. Nodes it does not know contribute their text; marks it does not know are ignored.
struct RichTextRenderer {

    let traits: UITraitCollection

    func attributedString(for document: RichText) -> NSAttributedString {
        let output = NSMutableAttributedString()
        appendBlocks(document.content ?? [document], to: output, context: Context(font: font(.body)))
        // Paragraphs end with a line break; the last one would leave an empty line.
        if output.string.hasSuffix("\n") {
            output.deleteCharacters(in: NSRange(location: output.length - 1, length: 1))
        }
        return output
    }

    /// The date line and title at the top of an article.
    func headline(title: String?, meta: String) -> NSAttributedString {
        let output = NSMutableAttributedString(string: meta, attributes: [
            .font: font(.subheadline), .foregroundColor: UIColor.secondaryLabel
        ])
        if let title, !title.isEmpty {
            let style = NSMutableParagraphStyle()
            style.paragraphSpacingBefore = 6
            output.append(NSAttributedString(string: "\n" + title, attributes: [
                .font: font(.title1, traits: .traitBold), .foregroundColor: UIColor.label, .paragraphStyle: style
            ]))
        }
        return output
    }

    func quote(text: String, source: String?) -> NSAttributedString {
        let output = NSMutableAttributedString(string: text, attributes: [
            .font: font(.title2, traits: .traitItalic), .foregroundColor: UIColor.label
        ])
        if let source, !source.isEmpty {
            let style = NSMutableParagraphStyle()
            style.paragraphSpacingBefore = 8
            output.append(NSAttributedString(string: "\n" + source, attributes: [
                .font: font(.footnote), .foregroundColor: UIColor.secondaryLabel, .paragraphStyle: style
            ]))
        }
        return output
    }

    // MARK: - Blocks

    private struct Context {
        var font: UIFont
        var color: UIColor = .label
        var indent: CGFloat = 0
        /// Bullet or number of the list item the block starts.
        var marker: String?
        var spacingBefore: CGFloat = 0
    }

    private func appendBlocks(_ nodes: [RichText], to output: NSMutableAttributedString, context: Context) {
        var context = context
        for node in nodes {
            appendBlock(node, to: output, context: context)
            // Only the first block of a list item carries its marker.
            context.marker = nil
        }
    }

    private func appendBlock(_ node: RichText, to output: NSMutableAttributedString, context: Context) {
        var context = context
        switch node.type {
        case "paragraph":
            appendParagraph(node, to: output, context: context)
        case "heading", "headline":
            let level = node.attrs?.level ?? 2
            context.font = font(level <= 1 ? .title1 : level == 2 ? .title2 : .title3, traits: .traitBold)
            context.spacingBefore = 10
            appendParagraph(node, to: output, context: context)
        case "bulletList", "bullet_list", "orderedList", "ordered_list":
            let isOrdered = node.type.hasPrefix("ordered")
            let start = node.attrs?.start ?? 1
            for (offset, item) in (node.content ?? []).enumerated() {
                var itemContext = context
                itemContext.marker = isOrdered ? "\(start + offset)." : "•"
                itemContext.indent += 24
                appendBlocks(item.content ?? [], to: output, context: itemContext)
            }
        case "blockquote":
            context.indent += 16
            context.color = .secondaryLabel
            context.font = font(.body, traits: .traitItalic)
            appendBlocks(node.content ?? [], to: output, context: context)
        case "codeBlock", "code_block":
            context.font = UIFontMetrics(forTextStyle: .body).scaledFont(for: .monospacedSystemFont(ofSize: 15, weight: .regular), compatibleWith: traits)
            appendParagraph(node, to: output, context: context)
        case "horizontalRule", "horizontal_rule":
            let style = NSMutableParagraphStyle()
            style.alignment = .center
            style.paragraphSpacing = 12
            output.append(NSAttributedString(string: "· · ·\n", attributes: [
                .font: context.font, .foregroundColor: UIColor.tertiaryLabel, .paragraphStyle: style
            ]))
        default:
            // An unknown node: keep what it holds.
            if node.content?.contains(where: { $0.type == "text" }) == true || node.text != nil {
                appendParagraph(node, to: output, context: context)
            } else {
                appendBlocks(node.content ?? [], to: output, context: context)
            }
        }
    }

    private func appendParagraph(_ node: RichText, to output: NSMutableAttributedString, context: Context) {
        let style = NSMutableParagraphStyle()
        style.paragraphSpacing = 12
        style.paragraphSpacingBefore = context.spacingBefore
        style.lineHeightMultiple = 1.08
        style.headIndent = context.indent
        style.firstLineHeadIndent = context.indent

        let paragraph = NSMutableAttributedString()
        if let marker = context.marker {
            // The marker hangs in the indent; a tab brings the text to the indent.
            style.firstLineHeadIndent = context.indent - 24
            style.tabStops = [NSTextTab(textAlignment: .natural, location: context.indent)]
            paragraph.append(NSAttributedString(string: marker + "\t", attributes: [.font: font(.body), .foregroundColor: UIColor.secondaryLabel]))
        }
        appendInline(node.text.map { [RichText(type: "text", text: $0, marks: node.marks)] } ?? node.content ?? [], to: paragraph, context: context)
        paragraph.append(NSAttributedString(string: "\n"))
        paragraph.addAttribute(.paragraphStyle, value: style, range: NSRange(location: 0, length: paragraph.length))
        output.append(paragraph)
    }

    // MARK: - Inline

    private func appendInline(_ nodes: [RichText], to output: NSMutableAttributedString, context: Context) {
        for node in nodes {
            switch node.type {
            case "text":
                output.append(NSAttributedString(string: node.text ?? "", attributes: attributes(for: node.marks ?? [], context: context)))
            case "hardBreak", "hard_break":
                // A line separator breaks the line and stays in the paragraph.
                output.append(NSAttributedString(string: "\u{2028}"))
            default:
                appendInline(node.content ?? [], to: output, context: context)
            }
        }
    }

    private func attributes(for marks: [RichText.Mark], context: Context) -> [NSAttributedString.Key: Any] {
        var fontTraits = context.font.fontDescriptor.symbolicTraits
        var attributes: [NSAttributedString.Key: Any] = [.foregroundColor: context.color]
        var font = context.font

        for mark in marks {
            switch mark.type {
            case "bold", "strong":
                fontTraits.insert(.traitBold)
            case "italic", "em":
                fontTraits.insert(.traitItalic)
            case "underline":
                attributes[.underlineStyle] = NSUnderlineStyle.single.rawValue
            case "strike", "strikethrough":
                attributes[.strikethroughStyle] = NSUnderlineStyle.single.rawValue
            case "code":
                font = UIFontMetrics(forTextStyle: .body).scaledFont(for: .monospacedSystemFont(ofSize: 15, weight: .regular), compatibleWith: traits)
            case "link":
                if let href = mark.attrs?.href, let url = URL(string: href) {
                    attributes[.link] = url
                }
            default:
                break
            }
        }

        if let descriptor = font.fontDescriptor.withSymbolicTraits(fontTraits) {
            font = UIFont(descriptor: descriptor, size: 0)
        }
        attributes[.font] = font
        return attributes
    }

    private func font(_ style: UIFont.TextStyle, traits symbolicTraits: UIFontDescriptor.SymbolicTraits = []) -> UIFont {
        let descriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: style, compatibleWith: traits)
        return UIFont(descriptor: descriptor.withSymbolicTraits(symbolicTraits) ?? descriptor, size: 0)
    }

}
