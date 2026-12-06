package com.lambdadigamma.festival.api

import com.lambdadigamma.festival.api.generated.models.Event
import com.lambdadigamma.festival.api.generated.models.FestivalV2AppConfigShow200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2EventsIndex200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2EventsShow200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2MapLayersIndex200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2NewsFeed200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2NewsShow200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2ScreensNews200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2StreamShow200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2VenuesIndex200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2VenuesShow200Response
import com.lambdadigamma.festival.api.generated.models.NewsItem
import com.lambdadigamma.festival.api.generated.models.PageSectionBlock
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
    }

    @Test
    fun `decodes a news article`() {
        val article = decode<FestivalV2NewsShow200Response>("news-article").data
        assertEquals(78, article.item.id)
        assertEquals(NewsItem.Kind.instagram, article.item.kind)
        assertIs<ContentBlock.Text>(article.blocks.single())
    }

    @Test
    fun `decodes the news screen with its blocks in order`() {
        val page = decode<FestivalV2ScreensNews200Response>("news-screen").data
        assertEquals("News", page.title)
        assertEquals(
            listOf("welcome-text", "anreise-banner", "latest", "instagram"),
            page.blocks.take(4).map { block ->
                when (block) {
                    is PageBlock.Section -> block.block.id
                    is PageBlock.Text -> block.block.id
                    is PageBlock.Banner -> block.block.id
                }
            },
        )
        val welcome = assertIs<PageBlock.Text>(page.blocks[0]).block
        assertEquals("Willkommen", welcome.heading)
        assertEquals("doc", welcome.text.type)
        val banner = assertIs<PageBlock.Banner>(page.blocks[1]).block
        assertEquals("Anreise", banner.title)
        assertEquals(1600, banner.image.width)
        assertEquals("01a24c06-f161-701c-be69-4c919f287973", banner.page?.id)
        assertNull(banner.url)
        assertNull(banner.post)
        val grid = assertIs<PageBlock.Section>(page.blocks[3]).block
        assertEquals(PageSectionBlock.Layout.grid, grid.layout)
        assertEquals("@moersfestival", grid.link?.title)
        assertTrue(grid.items.isNotEmpty())
    }

    @Test
    fun `decodes a page`() {
        val page = decode<FestivalV2ScreensNews200Response>("page").data
        assertEquals("01a24c06-f161-701c-be69-4c919f287973", page.id)
        assertEquals("Anreise", page.title)
        val text = assertIs<PageBlock.Text>(page.blocks.single()).block
        assertEquals("bulletList", text.text.content!![1].type)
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
