package com.lambdadigamma.news.presentation.list

import android.text.format.DateUtils
import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Card
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import com.lambdadigamma.core.ui.ThemedPreview
import com.lambdadigamma.news.R
import com.lambdadigamma.news.domain.NewsKind
import com.lambdadigamma.news.domain.NewsPost
import com.lambdadigamma.pages.content.PictureView
import java.util.Date

@Composable
fun NewsPostCard(post: NewsPost, onClick: () -> Unit, modifier: Modifier = Modifier) {
    val typography = MaterialTheme.typography
    val context = LocalContext.current

    Card(onClick = onClick, modifier = modifier) {
        (post.image ?: post.video?.posterUrl?.let { com.lambdadigamma.pages.content.Picture(url = it) })?.let { picture ->
            PictureView(
                picture = picture,
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(MaterialTheme.shapes.medium),
            )
        }

        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(6.dp),
        ) {
            Text(text = post.title, style = typography.bodyLarge, maxLines = 3)

            if (post.kind != NewsKind.Instagram) {
                post.summary?.takeIf { it.isNotBlank() }?.let { summary ->
                    Text(text = summary, style = typography.bodySmall, maxLines = 3)
                }
            }

            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                if (post.kind == NewsKind.Instagram) {
                    Image(
                        painter = painterResource(id = R.drawable.icons8_instagram),
                        contentDescription = "Instagram",
                        modifier = Modifier.size(24.dp),
                        colorFilter = ColorFilter.tint(MaterialTheme.colorScheme.onBackground),
                    )
                }
                post.publishedAt?.let { publishedAt ->
                    Text(
                        text = DateUtils.formatDateTime(
                            context,
                            publishedAt.time,
                            DateUtils.FORMAT_SHOW_TIME or DateUtils.FORMAT_SHOW_DATE or DateUtils.FORMAT_ABBREV_RELATIVE,
                        ),
                        style = typography.bodyMedium,
                    )
                }
            }
        }
    }
}

@Preview
@Composable
private fun NewsPostCardPreview() {
    ThemedPreview {
        NewsPostCard(
            post = NewsPost(
                id = 1,
                kind = NewsKind.Instagram,
                title = "Saturday, May 18th, witness \"HYPERPLEXIA - remapping the piano\" (CH) on stage of enni.eventhalle at 1:15 p.m.",
                summary = null,
                publishedAt = Date(),
                image = null,
                video = null,
                url = "https://www.instagram.com/p/example",
            ),
            onClick = {},
        )
    }
}
