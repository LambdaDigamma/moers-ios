package com.lambdadigamma.prosemirror.nodes

import kotlinx.parcelize.Parcelize

@Parcelize
data class NodeOrderedList(
    override val type: String = Companion.type,
    override val content: List<ProsemirrorNode>?,
    /** The number of the first item. */
    val start: Int = 1,
): NodeList {

    /** The number shown before the item at [position], counting the list's items only. */
    fun numberAt(position: Int): Int = start + position

    companion object {
        const val type = "orderedList"
    }

}