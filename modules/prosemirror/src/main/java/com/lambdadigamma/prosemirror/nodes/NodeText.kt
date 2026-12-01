package com.lambdadigamma.prosemirror.nodes

import kotlinx.parcelize.Parcelize

@Parcelize
data class NodeText(
    override val type: String = Companion.type,
    val text: String,
    val marks: List<MarkType> = listOf(),
): ProsemirrorNode {

    override val content: List<ProsemirrorNode>?
        get() = null

    companion object {
        const val type = "text"
    }

    override fun isBlank(): Boolean {
        return text.trim().isBlank()
    }

}

