package com.lambdadigamma.prosemirror.composable

import androidx.compose.foundation.layout.Column
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.tooling.preview.Preview
import com.lambdadigamma.prosemirror.Document
import com.lambdadigamma.prosemirror.nodes.NodeBulletList
import com.lambdadigamma.prosemirror.nodes.NodeList
import com.lambdadigamma.prosemirror.nodes.NodeListItem
import com.lambdadigamma.prosemirror.nodes.NodeOrderedList
import com.lambdadigamma.prosemirror.nodes.NodeText
import com.lambdadigamma.prosemirror.nodes.ProsemirrorNode


@Composable
fun BulletListRenderer(bulletList: NodeBulletList, modifier: Modifier = Modifier) {
    val marker = "•"

    ListItemsRenderer(listBlock = bulletList, modifier = modifier) { _, node ->
        val text = buildAnnotatedString {
            pushStyle(MaterialTheme.typography.bodyLarge.toSpanStyle())
            append("$marker ")
            appendMarkdownChildren(node, MaterialTheme.colorScheme)
            pop()
        }
        MarkdownText(text, MaterialTheme.typography.bodyLarge, modifier)
    }

}

@Composable
fun OrderedListRenderer(orderedList: NodeOrderedList, modifier: Modifier = Modifier) {
    ListItemsRenderer(orderedList, modifier) { position, node ->
        val text = buildAnnotatedString {
            pushStyle(MaterialTheme.typography.bodyLarge.toSpanStyle())
            append("${orderedList.numberAt(position)}. ")
            appendMarkdownChildren(node, MaterialTheme.colorScheme)
            pop()
        }
        MarkdownText(text, MaterialTheme.typography.bodyLarge, modifier)
    }
}

@Composable
fun ListItemsRenderer(
    listBlock: NodeList,
    modifier: Modifier = Modifier,
    item: @Composable (position: Int, node: ProsemirrorNode) -> Unit
) {
    Column(modifier = modifier) {
        var position = 0
        for (listItem in listBlock.content.orEmpty()) {
            when (listItem) {
                is NodeBulletList -> BulletListRenderer(listItem, modifier)
                is NodeOrderedList -> OrderedListRenderer(listItem, modifier)
                else -> item(position++, listItem)
            }
        }

    }
}

@Preview
@Composable
private fun BulletListPreview() {
    
    MaterialTheme {
        DocumentRenderer(document = Document(
            content = listOf(
                NodeBulletList(
                    content = listOf(
                        NodeListItem(
                            content = listOf(
                                NodeText(text = "Item 1")
                            )
                        ),
                        NodeListItem(
                            content = listOf(
                                NodeText(text = "Item 2")
                            )
                        )
                    )
                )
            )
        ))
    }
    
}