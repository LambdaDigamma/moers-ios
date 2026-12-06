package com.lambdadigamma.events.presentation.venue.composable

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.unit.dp
import coil3.compose.AsyncImage
import com.lambdadigamma.events.presentation.venue.headerAspectRatio
import com.lambdadigamma.pages.content.Picture

/**
 * The picture at the top of a venue, with its credits below it. The alt text is its content
 * description; without one the picture is decorative. When it fails to load, nothing is shown.
 */
@Composable
internal fun VenuePicture(
    picture: Picture,
    modifier: Modifier = Modifier,
) {
    var hasFailed by remember(picture.url) { mutableStateOf(false) }
    if (hasFailed) {
        return
    }

    val aspectRatio = picture.headerAspectRatio()

    Column(modifier = modifier.fillMaxWidth()) {
        AsyncImage(
            model = picture.url,
            contentDescription = picture.alt?.takeIf { it.isNotBlank() },
            contentScale = if (aspectRatio != null) ContentScale.Crop else ContentScale.FillWidth,
            onError = { hasFailed = true },
            modifier = Modifier
                .fillMaxWidth()
                .then(
                    if (aspectRatio != null) {
                        Modifier
                            .aspectRatio(aspectRatio)
                            .background(MaterialTheme.colorScheme.surfaceContainerHighest)
                    } else {
                        Modifier
                    }
                ),
        )

        picture.credits?.takeIf { it.isNotBlank() }?.let { credits ->
            Text(
                text = credits,
                style = MaterialTheme.typography.labelSmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(horizontal = 16.dp, vertical = 6.dp),
            )
        }
    }
}
