@file:OptIn(kotlin.time.ExperimentalTime::class)

package com.lambdadigamma.events.data

import com.lambdadigamma.events.data.local.EventDetailRowCached
import com.lambdadigamma.events.domain.ScheduleDisplayMode
import com.lambdadigamma.festival.api.generated.models.FestivalV2EventsShow200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2VenuesShow200Response
import com.lambdadigamma.pages.content.BodyBlock
import org.junit.jupiter.api.Test
import java.time.Instant
import java.util.Date
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

class ProgramMappingTest {

    private val eventDto = fixture<FestivalV2EventsShow200Response>("event").data
    private val venueDto = fixture<FestivalV2VenuesShow200Response>("venue").data

    @Test
    fun `maps an event with its venue and body to the domain`() {
        val detail = EventDetailRowCached(
            event = eventDto.toRow(),
            venue = venueDto.toRow(),
            isLiked = true,
        ).toDomain()!!

        val event = detail.event
        assertEquals(459, event.id)
        assertEquals("Wo die wilden Kinder wohnen", event.title)
        assertEquals(Date.from(Instant.parse("2025-06-06T15:00:00Z")), event.startDate)
        assertEquals(Date.from(Instant.parse("2025-06-06T16:00:00Z")), event.endDate)
        assertEquals(ScheduleDisplayMode.DATE_TIME, event.scheduleDisplay)
        assertEquals("moersify", event.venue?.name)
        assertEquals("Moers", event.venue?.addressLine2)
        assertTrue(event.isFavorite)
        assertEquals(eventDto.image?.url, event.image?.url)

        val heading = assertIs<BodyBlock.Text>(detail.body.first()).document.content.first()
        assertEquals("heading", heading.type)
        assertEquals(2, heading.level)
        assertEquals(2, detail.body.size)
    }

    @Test
    fun `stored rows that no longer decode are a cache miss`() {
        val row = eventDto.toRow()
        val venue = venueDto.toRow()
        fun detail(event: com.lambdadigamma.events.data.local.EventCached, venue: com.lambdadigamma.events.data.local.VenueCached? = null) =
            EventDetailRowCached(event = event, venue = venue, isLiked = false).toDomain()

        assertNotNull(detail(row, venue))
        assertNull(detail(row.copy(body = """[{"type":"poll"}]""")))
        assertNull(detail(row.copy(scheduleDisplay = "SOMEDAY")))
        assertNull(detail(row.copy(image = "{}")))
        assertNull(detail(row.copy(artists = "artists")))
        assertNull(detail(row, venue.copy(image = "[]")))
        assertNull(venue.copy(image = "[]").toDomain())
    }

    @Test
    fun `builds the search row from title, artists and venue name`() {
        val index = eventDto.copy(title = "Straße Trio", artists = listOf("Æon", "Noël"))
            .toSearchIndexRow(venueName = "Bühne Øst")

        assertEquals(459, index.eventId)
        assertEquals("strasse trio", index.normalizedName)
        assertEquals("aeon noel", index.normalizedArtists)
        assertEquals("buhne ost", index.normalizedPlaceName)
    }
}
