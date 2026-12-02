package com.lambdadigamma.pages.content

import com.lambdadigamma.prosemirror.Document
import com.lambdadigamma.prosemirror.nodes.HeadlineAttributes
import com.lambdadigamma.prosemirror.nodes.MarkLinkAttributes
import com.lambdadigamma.prosemirror.nodes.MarkType
import com.lambdadigamma.prosemirror.nodes.NodeBlockquote
import com.lambdadigamma.prosemirror.nodes.NodeBulletList
import com.lambdadigamma.prosemirror.nodes.NodeHardBreak
import com.lambdadigamma.prosemirror.nodes.NodeHeadline
import com.lambdadigamma.prosemirror.nodes.NodeHorizontalRule
import com.lambdadigamma.prosemirror.nodes.NodeListItem
import com.lambdadigamma.prosemirror.nodes.NodeOrderedList
import com.lambdadigamma.prosemirror.nodes.NodeParagraph
import com.lambdadigamma.prosemirror.nodes.NodeText
import com.lambdadigamma.prosemirror.nodes.ProsemirrorNode

/**
 * The prosemirror renderer's document for a rich text. Unknown nodes keep their text and
 * children; unknown marks are dropped.
 */
fun RichText.toDocument(): Document = Document(content = content.mapNotNull { it.toNode() })

private fun RichText.toNode(): ProsemirrorNode? {
    val children = content.mapNotNull { it.toNode() }
    return when (type) {
        "paragraph" -> NodeParagraph(content = children)
        "heading" -> NodeHeadline(content = children, attributes = HeadlineAttributes(level = level ?: 1))
        "text" -> text?.let { NodeText(text = it, marks = marks.mapNotNull { mark -> mark.toMark() }) }
        "hardBreak" -> NodeHardBreak()
        "horizontalRule" -> NodeHorizontalRule()
        "bulletList" -> NodeBulletList(content = children)
        "orderedList" -> NodeOrderedList(content = children, start = start ?: 1)
        "listItem" -> NodeListItem(content = children)
        "blockquote" -> NodeBlockquote(content = children)
        else -> when {
            text != null -> NodeText(text = text)
            children.isNotEmpty() -> NodeParagraph(content = children)
            else -> null
        }
    }
}

private fun RichTextMarkup.toMark(): MarkType? = when (type) {
    "bold" -> MarkType.Bold
    "italic" -> MarkType.Italic
    "underline" -> MarkType.Underline
    "strike" -> MarkType.Strike
    "link" -> href?.let { MarkType.Link(MarkLinkAttributes(it)) }
    else -> null
}
