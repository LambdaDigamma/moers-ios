package com.lambdadigamma.festival.api

import com.lambdadigamma.festival.api.generated.models.Event
import com.lambdadigamma.festival.api.generated.models.FestivalV2AppConfigShow200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2EventsIndex200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2EventsShow200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2MapLayersIndex200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2NewsFeed200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2NewsShow200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2StreamShow200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2VenuesIndex200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2VenuesShow200Response
import com.lambdadigamma.festival.api.generated.models.NewsItem
import org.junit.jupiter.api.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlin.time.Instant

/** Decodes a real response of every operation through the generated models. */
class FixtureDecodingTest {

    @Test
    fun `decodes app config`() {
        val config = decode<FestivalV2AppConfigShow200Response>("app-config").data
        assertFalse(config.forceUpdate)
        assertFalse(config.enableClosing)
    }

    @Test
    fun `decodes all events with their bodies`() {
        val events = decode<FestivalV2EventsIndex200Response>("events").data
        assertEquals(125, events.size)
        assertTrue(events.any { it.image == null }, "events without a picture leave the image out")
        assertTrue(events.flatMap { it.body }.all { it is ContentBlock.Text })
    }

    @Test
    fun `decodes one event`() {
        val event = decode<FestivalV2EventsShow200Response>("event").data
        assertEquals(459, event.id)
        assertEquals("Wo die wilden Kinder wohnen", event.title)
        assertEquals(Instant.parse("2025-06-06T15:00:00Z"), event.startDate)
        assertEquals(Event.ScheduleDisplay.date_time, event.scheduleDisplay)
        assertEquals(2, event.venueId)
        assertNotNull(event.image)
        val heading = assertIs<ContentBlock.Text>(event.body.first()).block.text.content!!.first()
        assertEquals("heading", heading.type)
        assertEquals(2, heading.level)
    }

    @Test
    fun `decodes map layers`() {
        val layers = decode<FestivalV2MapLayersIndex200Response>("map-layers").data
        assertEquals(
            listOf("surfaces", "dorf", "camping", "stages", "tickets", "toilets", "medical_service", "transportation"),
            layers.map { it.key },
        )
    }

    @Test
    fun `decodes the news feed`() {
        val feed = decode<FestivalV2NewsFeed200Response>("news-feed").data
        assertTrue(feed.sections.isNotEmpty())
        assertTrue(feed.sections.all { it.items.isNotEmpty() })
        assertTrue(feed.sections.flatMap { it.items }.none { it.kind == NewsItem.Kind.unknown_default_open_api })
    }

    @Test
    fun `decodes a news article`() {
        val article = decode<FestivalV2NewsShow200Response>("news-article").data
        assertEquals(78, article.item.id)
        assertEquals(NewsItem.Kind.instagram, article.item.kind)
        assertIs<ContentBlock.Text>(article.blocks.single())
    }

    @Test
    fun `decodes the stream`() {
        val stream = decode<FestivalV2StreamShow200Response>("stream").data
        assertNull(stream.url)
        assertNull(stream.startsAt)
        assertTrue(stream.eventIds.isEmpty())
    }

    @Test
    fun `decodes venues`() {
        val venues = decode<FestivalV2VenuesIndex200Response>("venues").data
        assertTrue(venues.isNotEmpty())
        val venue = decode<FestivalV2VenuesShow200Response>("venue").data
        assertEquals("moersify", venue.name)
        assertEquals("Moers", venue.postalTown)
        assertNull(venue.image)
    }

    private inline fun <reified T> decode(name: String): T {
        val text = requireNotNull(javaClass.getResource("/fixtures/$name.json")) { "fixture $name" }.readText()
        return FestivalJson.decodeFromString<T>(text)
    }
}
