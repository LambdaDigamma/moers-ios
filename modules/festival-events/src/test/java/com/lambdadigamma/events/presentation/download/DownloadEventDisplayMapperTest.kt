package com.lambdadigamma.events.presentation.download

import com.lambdadigamma.events.domain.Event
import com.lambdadigamma.events.domain.EventDetail
import com.lambdadigamma.events.domain.ScheduleDisplayMode
import com.lambdadigamma.pages.content.BodyBlock
import com.lambdadigamma.pages.content.Picture
import com.lambdadigamma.pages.content.RichText
import org.junit.jupiter.api.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class DownloadEventDisplayMapperTest {

    @Test
    fun `should hide image row state when event has no pictures`() {
        val displayable = eventDetail(body = listOf(BodyBlock.Text(RichText(type = "doc")))).toDownloadDisplayable()

        assertFalse(displayable.hasMediaAvailable)
        assertFalse(displayable.hasMediaDownloaded)
    }

    @Test
    fun `should collect the pictures of the event and its body`() {
        val detail = eventDetail(
            image = Picture(url = "https://moers.app/cover.jpg"),
            body = listOf(
                BodyBlock.Image(Picture(url = "https://moers.app/a.jpg"), caption = null),
                BodyBlock.Gallery(listOf(Picture(url = "https://moers.app/a.jpg"), Picture(url = "https://moers.app/b.jpg"))),
            ),
        )

        assertEquals(
            listOf("https://moers.app/cover.jpg", "https://moers.app/a.jpg", "https://moers.app/b.jpg"),
            detail.downloadMediaUrls(),
        )
    }

    @Test
    fun `should mark media downloaded only when downloadable media exists`() {
        val withMedia = eventDetail(id = 1, image = Picture(url = "https://moers.app/cover.jpg"))
        val withoutMedia = eventDetail(id = 2)

        assertTrue(withMedia.toDownloadDisplayable(mediaDownloadedEventIds = setOf(1, 2)).hasMediaDownloaded)
        assertFalse(withoutMedia.toDownloadDisplayable(mediaDownloadedEventIds = setOf(1, 2)).hasMediaDownloaded)
    }

    @Test
    fun `a stored event without body blocks counts as downloaded`() {
        val row = eventDetail(body = emptyList()).toDownloadDisplayable().toRowState()

        assertEquals(DownloadEventState.DOWNLOADED, row.contentState)
        assertEquals(null, row.imageState)
    }

    private fun eventDetail(
        id: Int = 1,
        image: Picture? = null,
        body: List<BodyBlock> = emptyList(),
    ) = EventDetail(
        event = Event(
            id = id,
            title = "Event $id",
            startDate = null,
            endDate = null,
            scheduleDisplay = ScheduleDisplayMode.DATE_TIME,
            isOpenEnd = false,
            artists = emptyList(),
            venue = null,
            image = image,
            url = null,
            isFavorite = false,
        ),
        body = body,
    )
}
