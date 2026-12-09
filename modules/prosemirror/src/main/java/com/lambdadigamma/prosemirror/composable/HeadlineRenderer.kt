package com.lambdadigamma.prosemirror.composable

import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import com.lambdadigamma.prosemirror.nodes.NodeHeadline

@Composable
fun HeadlineRenderer(headline: NodeHeadline) {
    val style = headlineStyle(headline.attributes?.level ?: 1)
    val styledText = buildAnnotatedString {
        pushStyle(style.toSpanStyle())
        appendMarkdownChildren(headline, MaterialTheme.colorScheme)
        pop()
    }
    MarkdownText(styledText, style)
}

@Composable
private fun headlineStyle(level: Int): TextStyle = when (level) {
    1 -> MaterialTheme.typography.headlineSmall
    2 -> MaterialTheme.typography.titleLarge
    3 -> MaterialTheme.typography.titleMedium
    else -> MaterialTheme.typography.titleSmall
}
