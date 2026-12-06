package com.lambdadigamma.news.presentation.list

import androidx.compose.ui.unit.dp
import com.lambdadigamma.news.domain.NewsKind
import com.lambdadigamma.news.domain.NewsPost
import com.lambdadigamma.pages.content.Picture
import com.lambdadigamma.pages.content.VideoClip
import org.junit.jupiter.api.Test
import java.util.Date
import kotlin.test.assertEquals
import kotlin.test.assertNull

class NewsFeedLayoutTest {

    @Test
    fun `content keeps to a column in a wide window`() {
        assertEquals(16.dp, NewsFeedLayout.margin(360.dp))
        assertEquals(100.dp, NewsFeedLayout.margin(1_200.dp))
    }

    @Test
    fun `the next story card shows at the edge, a single one takes the width`() {
        assertEquals(300.dp, NewsFeedLayout.storyCardWidth(contentWidth = 328.dp, cardCount = 3))
        assertEquals(380.dp, NewsFeedLayout.storyCardWidth(contentWidth = 700.dp, cardCount = 3))
        assertEquals(328.dp, NewsFeedLayout.storyCardWidth(contentWidth = 328.dp, cardCount = 1))
        assertEquals(520.dp, NewsFeedLayout.storyCardWidth(contentWidth = 700.dp, cardCount = 1))
    }

    @Test
    fun `the grid has at least three columns and more in wide windows`() {
        assertEquals(3, NewsFeedLayout.gridColumns(328.dp))
        assertEquals(6, NewsFeedLayout.gridColumns(1_000.dp))
    }

    @Test
    fun `a post is shown with its picture or else the poster of its clip`() {
        val picture = Picture(url = "https://example.org/picture.jpg")
        val clip = VideoClip(
            url = "https://example.org/clip.m3u8",
            posterUrl = "https://example.org/poster.jpg",
            width = 1080,
            height = 1920,
        )

        assertEquals(picture, post(image = picture, video = clip).coverPicture)
        assertEquals(
            Picture(url = "https://example.org/poster.jpg", width = 1080, height = 1920),
            post(video = clip).coverPicture,
        )
        assertNull(post(video = clip.copy(posterUrl = null)).coverPicture)
    }

    @Test
    fun `a banner keeps the shape of its picture, or 16 to 9 when its size is unknown`() {
        val picture = Picture(url = "https://example.org/banner.jpg")

        assertEquals(16f / 9f, picture.copy(width = 1600, height = 900).bannerAspectRatio)
        assertEquals(0.8f, picture.copy(width = 1080, height = 1350).bannerAspectRatio)
        assertEquals(16f / 9f, picture.bannerAspectRatio)
        assertEquals(16f / 9f, picture.copy(width = 1600, height = 0).bannerAspectRatio)
        assertEquals(16f / 9f, picture.copy(width = null, height = 900).bannerAspectRatio)
    }

    @Test
    fun `a clip shows its length in minutes and seconds`() {
        val clip = VideoClip(url = "https://example.org/clip.m3u8")

        assertEquals("0:34", post(video = clip.copy(durationSeconds = 34.4)).durationText)
        assertEquals("12:05", post(video = clip.copy(durationSeconds = 725.0)).durationText)
        assertNull(post(video = clip.copy(durationSeconds = 0.0)).durationText)
        assertNull(post(video = clip).durationText)
    }

    @Test
    fun `the meta line names Instagram as the source`() {
        assertEquals("Yesterday · Instagram", post(kind = NewsKind.Instagram).metaText("Yesterday"))
        assertEquals("Instagram", post(kind = NewsKind.Instagram).metaText(null))
        assertEquals("Yesterday", post(kind = NewsKind.Article).metaText("Yesterday"))
        assertEquals("", post(kind = NewsKind.Video).metaText(null))
    }

    private fun post(
        kind: NewsKind = NewsKind.Video,
        image: Picture? = null,
        video: VideoClip? = null,
    ) = NewsPost(
        id = 1,
        kind = kind,
        title = "Post",
        summary = null,
        publishedAt = Date(0),
        image = image,
        video = video,
        url = "https://example.org/post",
    )
}
