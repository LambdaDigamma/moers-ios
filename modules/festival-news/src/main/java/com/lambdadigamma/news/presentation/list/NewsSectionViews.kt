package com.lambdadigamma.news.presentation.list

import android.content.Context
import android.text.format.DateUtils
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.PageSize
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.lambdadigamma.news.R
import com.lambdadigamma.news.domain.NewsPost
import com.lambdadigamma.news.domain.PageBlock
import com.lambdadigamma.pages.content.PictureView
import com.lambdadigamma.pages.content.RichTextView
import java.util.Calendar
import java.util.Date

private val storyShape = RoundedCornerShape(20.dp)
private val bannerShape = RoundedCornerShape(20.dp)
private val rowPictureShape = RoundedCornerShape(12.dp)
private val tileShape = RoundedCornerShape(6.dp)
private const val ROW_TITLE_LINES = 3
private const val PLAY_BADGE_ALPHA = 0.55f

/** Hero: large cards that page sideways, the next one showing at the edge. */
@Composable
internal fun NewsStoryPager(
    posts: List<NewsPost>,
    margin: Dp,
    contentWidth: Dp,
    onPostClick: (NewsPost) -> Unit,
    modifier: Modifier = Modifier,
) {
    val pagerState = rememberPagerState { posts.size }
    val cardWidth = NewsFeedLayout.storyCardWidth(contentWidth, posts.size)

    HorizontalPager(
        state = pagerState,
        pageSize = PageSize.Fixed(cardWidth),
        contentPadding = PaddingValues(horizontal = margin),
        pageSpacing = NewsFeedLayout.cardSpacing,
        verticalAlignment = Alignment.Top,
        key = { page -> posts[page].id },
        modifier = modifier.fillMaxWidth(),
    ) { page ->
        NewsMediaCard(
            post = posts[page],
            style = NewsCardStyle.Story,
            onClick = { onPostClick(posts[page]) },
            modifier = Modifier.width(cardWidth),
        )
    }
}

/** Videos: a row of upright clips with a play mark; a tap opens the post. */
@Composable
internal fun NewsClipRow(
    posts: List<NewsPost>,
    margin: Dp,
    onPostClick: (NewsPost) -> Unit,
    modifier: Modifier = Modifier,
) {
    LazyRow(
        contentPadding = PaddingValues(horizontal = margin),
        horizontalArrangement = Arrangement.spacedBy(NewsFeedLayout.cardSpacing),
        verticalAlignment = Alignment.Top,
        modifier = modifier.fillMaxWidth(),
    ) {
        items(posts, key = { it.id }) { post ->
            NewsMediaCard(
                post = post,
                style = NewsCardStyle.Clip,
                onClick = { onPostClick(post) },
                modifier = Modifier.width(NewsFeedLayout.clipCardWidth),
            )
        }
    }
}

/** A picture with the date and title below it. Titles keep their lines, so cards in a row align. */
@Composable
private fun NewsMediaCard(
    post: NewsPost,
    style: NewsCardStyle,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val metaText = post.metaText(newsDateText(LocalContext.current, post.publishedAt))

    Column(
        modifier = modifier
            .clip(storyShape)
            .clickable(role = Role.Button, onClick = onClick),
    ) {
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .aspectRatio(1f / style.mediaAspect)
                .clip(storyShape)
                .background(MaterialTheme.colorScheme.surfaceContainerHighest),
        ) {
            post.coverPicture?.let { picture ->
                PictureView(
                    picture = picture.copy(alt = null),
                    contentScale = ContentScale.Crop,
                    alignment = Alignment.Center,
                    modifier = Modifier.fillMaxSize(),
                )
            }
            if (post.video != null) {
                PlayBadge(
                    durationText = post.durationText,
                    modifier = Modifier
                        .align(Alignment.BottomStart)
                        .padding(10.dp),
                )
            }
        }
        Text(
            text = metaText,
            style = MaterialTheme.typography.labelMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
            modifier = Modifier.padding(start = 4.dp, top = 10.dp, end = 4.dp),
        )
        Text(
            text = post.title,
            style = when (style) {
                NewsCardStyle.Story -> MaterialTheme.typography.titleMedium
                NewsCardStyle.Clip -> MaterialTheme.typography.titleSmall
            },
            fontWeight = FontWeight.Bold,
            color = MaterialTheme.colorScheme.onSurface,
            minLines = style.titleLines,
            maxLines = style.titleLines,
            overflow = TextOverflow.Ellipsis,
            modifier = Modifier.padding(start = 4.dp, top = 2.dp, end = 4.dp, bottom = 4.dp),
        )
    }
}

@Composable
private fun PlayBadge(durationText: String?, modifier: Modifier = Modifier) {
    Surface(
        shape = RoundedCornerShape(percent = 50),
        color = Color.Black.copy(alpha = PLAY_BADGE_ALPHA),
        contentColor = Color.White,
        modifier = modifier,
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(4.dp),
            modifier = Modifier.padding(start = 6.dp, top = 4.dp, end = 8.dp, bottom = 4.dp),
        ) {
            Icon(
                imageVector = Icons.Rounded.PlayArrow,
                contentDescription = stringResource(R.string.news_video),
                modifier = Modifier.size(16.dp),
            )
            durationText?.let { Text(text = it, style = MaterialTheme.typography.labelMedium) }
        }
    }
}

/** List: title and date, with a small picture at the trailing edge. */
@Composable
internal fun NewsPostRow(
    post: NewsPost,
    showsDivider: Boolean,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val metaText = post.metaText(newsDateText(LocalContext.current, post.publishedAt))

    Column(modifier = modifier.clickable(role = Role.Button, onClick = onClick)) {
        Row(
            horizontalArrangement = Arrangement.spacedBy(16.dp),
            verticalAlignment = Alignment.Top,
            modifier = Modifier
                .fillMaxWidth()
                .padding(vertical = 14.dp),
        ) {
            Column(
                verticalArrangement = Arrangement.spacedBy(4.dp),
                modifier = Modifier.weight(1f),
            ) {
                Text(
                    text = post.title,
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.SemiBold,
                    color = MaterialTheme.colorScheme.onSurface,
                    maxLines = ROW_TITLE_LINES,
                    overflow = TextOverflow.Ellipsis,
                )
                if (metaText.isNotEmpty()) {
                    Text(
                        text = metaText,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
            }
            post.coverPicture?.let { picture ->
                PictureView(
                    picture = picture.copy(alt = null),
                    contentScale = ContentScale.Crop,
                    alignment = Alignment.Center,
                    modifier = Modifier
                        .width(NewsFeedLayout.rowPictureWidth)
                        .aspectRatio(1f / NewsCardStyle.Story.mediaAspect)
                        .clip(rowPictureShape)
                        .background(MaterialTheme.colorScheme.surfaceContainerHighest),
                )
            }
        }
        if (showsDivider) {
            HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)
        }
    }
}

/** Grid: a row of square picture tiles, as on Instagram; empty places of the last row stay empty. */
@Composable
internal fun NewsTileRow(
    posts: List<NewsPost>,
    columns: Int,
    onPostClick: (NewsPost) -> Unit,
    modifier: Modifier = Modifier,
) {
    Row(
        horizontalArrangement = Arrangement.spacedBy(NewsFeedLayout.tileSpacing),
        modifier = modifier.fillMaxWidth(),
    ) {
        posts.forEach { post ->
            NewsTile(post = post, onClick = { onPostClick(post) }, modifier = Modifier.weight(1f))
        }
        repeat(columns - posts.size) {
            Spacer(modifier = Modifier.weight(1f))
        }
    }
}

@Composable
private fun NewsTile(post: NewsPost, onClick: () -> Unit, modifier: Modifier = Modifier) {
    val description = post.metaText(newsDateText(LocalContext.current, post.publishedAt))
        .let { metaText -> listOf(post.title.ifBlank { post.coverPicture?.alt.orEmpty() }, metaText) }
        .filter { it.isNotBlank() }
        .joinToString(", ")
    val picture = post.coverPicture

    Box(
        modifier = modifier
            .aspectRatio(1f)
            .clip(tileShape)
            .background(MaterialTheme.colorScheme.surfaceContainerHighest)
            .clickable(role = Role.Button, onClick = onClick)
            .semantics { contentDescription = description },
    ) {
        if (picture != null) {
            PictureView(
                picture = picture.copy(alt = null),
                contentScale = ContentScale.Crop,
                alignment = Alignment.Center,
                modifier = Modifier.fillMaxSize(),
            )
        } else {
            Text(
                text = post.title,
                style = MaterialTheme.typography.labelSmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                overflow = TextOverflow.Ellipsis,
                modifier = Modifier.padding(8.dp),
            )
        }
    }
}

/** Text: a heading like a section's, then the rich text; its links open in the browser. */
@Composable
internal fun NewsTextBlock(
    block: PageBlock.Text,
    modifier: Modifier = Modifier,
) {
    Column(
        verticalArrangement = Arrangement.spacedBy(8.dp),
        modifier = modifier.fillMaxWidth(),
    ) {
        block.heading?.let { heading ->
            Text(
                text = heading,
                style = MaterialTheme.typography.titleLarge,
                fontWeight = FontWeight.SemiBold,
            )
        }
        RichTextView(text = block.text)
    }
}

/**
 * Banner: a picture in its own shape with the title and subtitle below it. It is a button only
 * when it leads somewhere ([onClick] is not null).
 */
@Composable
internal fun NewsBanner(
    block: PageBlock.Banner,
    onClick: (() -> Unit)?,
    modifier: Modifier = Modifier,
) {
    Column(
        verticalArrangement = Arrangement.spacedBy(10.dp),
        modifier = modifier
            .fillMaxWidth()
            .clip(bannerShape)
            .then(if (onClick != null) Modifier.clickable(role = Role.Button, onClick = onClick) else Modifier),
    ) {
        PictureView(
            picture = block.picture,
            contentScale = ContentScale.Crop,
            alignment = Alignment.Center,
            modifier = Modifier
                .fillMaxWidth()
                .aspectRatio(block.picture.bannerAspectRatio)
                .clip(bannerShape)
                .background(MaterialTheme.colorScheme.surfaceContainerHighest),
        )
        Column(
            verticalArrangement = Arrangement.spacedBy(2.dp),
            modifier = Modifier.padding(start = 4.dp, end = 4.dp, bottom = 4.dp),
        ) {
            Text(
                text = block.title,
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Bold,
                color = MaterialTheme.colorScheme.onSurface,
            )
            block.subtitle?.let { subtitle ->
                Text(
                    text = subtitle,
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
        }
    }
}

private const val DAYS_SHOWN_RELATIVE = 7

/** A relative date within the last week, the day and month after that, with the year when it is not this one. */
internal fun newsDateText(context: Context, date: Date?, now: Long = System.currentTimeMillis()): String? = date?.let {
    val age = now - date.time
    if (age in 0 until DAYS_SHOWN_RELATIVE * DateUtils.DAY_IN_MILLIS) {
        DateUtils.getRelativeTimeSpanString(date.time, now, DateUtils.MINUTE_IN_MILLIS).toString()
    } else {
        val isThisYear = Calendar.getInstance().run {
            timeInMillis = now
            val year = get(Calendar.YEAR)
            timeInMillis = date.time
            get(Calendar.YEAR) == year
        }
        val yearFlag = if (isThisYear) DateUtils.FORMAT_NO_YEAR else DateUtils.FORMAT_SHOW_YEAR
        DateUtils.formatDateTime(context, date.time, DateUtils.FORMAT_SHOW_DATE or yearFlag)
    }
}
