package com.lambdadigamma.news.presentation.list

import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.max
import androidx.compose.ui.unit.min
import com.lambdadigamma.news.domain.NewsKind
import com.lambdadigamma.news.domain.NewsPost
import com.lambdadigamma.pages.content.Picture
import kotlin.math.roundToInt

/** Sizes of a page's blocks, as on iOS: one kind of section per [com.lambdadigamma.news.domain.NewsLayout]. */
internal object NewsFeedLayout {

    val sectionSpacing = 32.dp
    val cardSpacing = 12.dp
    val tileSpacing = 4.dp
    val clipCardWidth = 180.dp
    val rowPictureWidth = 84.dp

    private val minimumMargin = 16.dp
    private val maximumContentWidth = 1_000.dp
    private val peekOfNextCard = 28.dp
    private val maximumStoryWidth = 380.dp
    private val maximumSingleStoryWidth = 520.dp
    private val minimumTileWidth = 150.dp
    private const val MINIMUM_GRID_COLUMNS = 3

    /** Content keeps to a column in a wide window; rows that scroll sideways still reach the edges. */
    fun margin(width: Dp): Dp = max(minimumMargin, (width - maximumContentWidth) / 2)

    /** Wide enough that the next card shows at the trailing edge, so the row reads as one that pages. */
    fun storyCardWidth(contentWidth: Dp, cardCount: Int): Dp = if (cardCount > 1) {
        min(contentWidth - peekOfNextCard, maximumStoryWidth)
    } else {
        min(contentWidth, maximumSingleStoryWidth)
    }

    fun gridColumns(contentWidth: Dp): Int =
        maxOf(MINIMUM_GRID_COLUMNS, (contentWidth / minimumTileWidth).toInt())
}

/** A card of a row that scrolls sideways: a picture with a title below it. */
internal enum class NewsCardStyle(
    /** Height of the picture relative to its width. */
    val mediaAspect: Float,
    /** Lines kept for the title, so the cards of a row line up. */
    val titleLines: Int,
) {
    /** Hero: Instagram pictures are 4:5 and often carry lettering, so stories show them uncropped. */
    Story(mediaAspect = 5f / 4f, titleLines = 3),

    /** Videos: upright 9:16 reels. */
    Clip(mediaAspect = 16f / 9f, titleLines = 2),
}

private const val SECONDS_PER_MINUTE = 60
private const val DEFAULT_BANNER_ASPECT_RATIO = 16f / 9f

/** The width-to-height ratio a banner draws its picture in: the picture's own, or 16:9 when its size is unknown. */
internal val Picture.bannerAspectRatio: Float
    get() {
        val width = width?.takeIf { it > 0 } ?: return DEFAULT_BANNER_ASPECT_RATIO
        val height = height?.takeIf { it > 0 } ?: return DEFAULT_BANNER_ASPECT_RATIO
        return width.toFloat() / height
    }

/** The picture a post is shown with: its own, or the poster of its clip. */
internal val NewsPost.coverPicture: Picture?
    get() = image ?: video?.posterUrl?.let { posterUrl ->
        Picture(url = posterUrl, width = video.width, height = video.height)
    }

/** The length of the post's clip, such as 0:34; null without a known length. */
internal val NewsPost.durationText: String?
    get() {
        val seconds = video?.durationSeconds?.takeIf { it > 0 }?.roundToInt() ?: return null
        return "${seconds / SECONDS_PER_MINUTE}:${(seconds % SECONDS_PER_MINUTE).toString().padStart(2, '0')}"
    }

/** The line below a title: when the post was published and where it comes from. */
internal fun NewsPost.metaText(dateText: String?): String =
    listOfNotNull(dateText, "Instagram".takeIf { kind == NewsKind.Instagram }).joinToString(" · ")
