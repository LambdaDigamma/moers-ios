package com.lambdadigamma.prosemirror.nodes

import kotlinx.parcelize.Parcelize

@Parcelize
data class NodeParagraph(
    override val type: String = Companion.type,
    override val content: List<ProsemirrorNode>? = listOf(),
): ProsemirrorNode {

    companion object {
        const val type = "paragraph"
    }

}