package com.lambdadigamma.pages.content

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.OpenInNew
import androidx.compose.material.icons.rounded.PlayCircleOutline
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedCard
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.unit.dp
import coil3.compose.AsyncImage
import com.lambdadigamma.prosemirror.composable.DocumentRenderer

/** Renders the body of an event or a post. */
@Composable
fun BodyRenderer(
    body: List<BodyBlock>,
    modifier: Modifier = Modifier,
) {
    Column(
        modifier = modifier,
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        body.forEach { block -> BodyBlockItem(block) }
    }
}

@Composable
private fun BodyBlockItem(block: BodyBlock) {
    val uriHandler = LocalUriHandler.current
    when (block) {
        is BodyBlock.Text -> RichTextView(
            text = block.document,
            modifier = Modifier.padding(horizontal = 16.dp),
        )

        is BodyBlock.Image -> Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
            PictureView(block.picture, Modifier.fillMaxWidth())
            Caption(block.caption ?: block.picture.credits)
        }

        is BodyBlock.Gallery -> LazyRow(
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            contentPadding = androidx.compose.foundation.layout.PaddingValues(horizontal = 16.dp),
        ) {
            items(block.pictures) { picture ->
                PictureView(
                    picture = picture,
                    modifier = Modifier
                        .height(220.dp)
                        .clip(RoundedCornerShape(12.dp)),
                    contentScale = ContentScale.FillHeight,
                )
            }
        }

        is BodyBlock.Video -> Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Box(contentAlignment = Alignment.Center) {
                block.video.posterUrl?.let { poster ->
                    AsyncImage(
                        model = poster,
                        contentDescription = block.caption,
                        contentScale = ContentScale.FillWidth,
                        modifier = Modifier.fillMaxWidth(),
                    )
                }
                Icon(
                    imageVector = Icons.Rounded.PlayCircleOutline,
                    contentDescription = block.caption,
                    modifier = Modifier
                        .size(64.dp)
                        .padding(8.dp),
                )
            }
            OutlinedCard(
                onClick = { uriHandler.openUri(block.video.url) },
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp),
            ) {
                LinkRow(title = block.caption ?: block.video.url)
            }
        }

        is BodyBlock.Quote -> Column(
            modifier = Modifier.padding(horizontal = 24.dp),
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            Text(
                text = block.text,
                style = MaterialTheme.typography.titleMedium,
                fontStyle = FontStyle.Italic,
            )
            block.source?.let { source ->
                Text(
                    text = "— $source",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
        }

        is BodyBlock.Link -> OutlinedCard(
            onClick = { uriHandler.openUri(block.url) },
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp),
        ) {
            LinkRow(title = block.title)
        }
    }
}

@Composable
private fun LinkRow(title: String) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(16.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Text(
            text = title,
            style = MaterialTheme.typography.titleSmall,
            modifier = Modifier.weight(1f),
        )
        Icon(imageVector = Icons.AutoMirrored.Rounded.OpenInNew, contentDescription = null)
    }
}

@Composable
private fun Caption(text: String?) {
    text?.takeIf { it.isNotBlank() }?.let {
        Text(
            text = it,
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.padding(horizontal = 16.dp),
        )
    }
}

/** Renders a rich text, such as a text block of a body or a page; links open in the browser. */
@Composable
fun RichTextView(
    text: RichText,
    modifier: Modifier = Modifier,
) {
    DocumentRenderer(document = text.toDocument(), modifier = modifier)
}

/** Loads a picture; its alt text is the content description. */
@Composable
fun PictureView(
    picture: Picture,
    modifier: Modifier = Modifier,
    contentScale: ContentScale = ContentScale.FillWidth,
    alignment: Alignment = Alignment.TopCenter,
) {
    AsyncImage(
        model = picture.url,
        contentDescription = picture.alt,
        contentScale = contentScale,
        alignment = alignment,
        modifier = modifier,
    )
}
