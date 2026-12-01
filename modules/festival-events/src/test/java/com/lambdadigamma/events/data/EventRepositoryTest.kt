package com.lambdadigamma.events.data

import com.lambdadigamma.core.refresh.FakeRefreshMetadataStore
import com.lambdadigamma.core.refresh.RefreshMetadataKey
import com.lambdadigamma.events.data.local.EventCached
import com.lambdadigamma.events.data.local.EventDao
import com.lambdadigamma.events.data.local.EventSearchIndexCached
import com.lambdadigamma.events.data.local.LikedEventCached
import com.lambdadigamma.events.data.local.VenueCached
import com.lambdadigamma.festival.api.generated.models.FestivalV2EventsIndex200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2VenuesIndex200Response
import io.mockk.coEvery
import io.mockk.coVerify
import io.mockk.mockk
import io.mockk.slot
import kotlinx.coroutines.test.runTest
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.assertThrows
import java.io.IOException
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class EventRepositoryTest {

    private val dao = mockk<EventDao>(relaxed = true)
    private val refreshMetadataStore = FakeRefreshMetadataStore()

    @Test
    fun `refresh stores all events, venues and the search index together`() = runTest {
        val events = slot<List<EventCached>>()
        val venues = slot<List<VenueCached>>()
        val searchIndex = slot<List<EventSearchIndexCached>>()
        coEvery { dao.replaceProgram(capture(events), capture(venues), capture(searchIndex)) } returns Unit
        val repository = EventRepository(FakeEventsApi(), FakeVenuesApi(), dao, refreshMetadataStore)

        repository.refresh()

        val eventDtos = fixture<FestivalV2EventsIndex200Response>("events").data
        val venueDtos = fixture<FestivalV2VenuesIndex200Response>("venues").data
        assertEquals(eventDtos.map { it.id }, events.captured.map { it.id })
        assertEquals(venueDtos.map { it.id.toLong() }, venues.captured.map { it.id })
        assertEquals(eventDtos.map { it.id }, searchIndex.captured.map { it.eventId })
        val eventAtVenue = eventDtos.first { it.venueId != null }
        val venueName = venueDtos.first { it.id == eventAtVenue.venueId }.name
        assertEquals(
            com.lambdadigamma.events.data.search.EventSearchTextNormalizer.normalize(venueName),
            searchIndex.captured.first { it.eventId == eventAtVenue.id }.normalizedPlaceName,
        )
        assertEquals(listOf(RefreshMetadataKey.TIMETABLE), refreshMetadataStore.markedKeys)
    }

    @Test
    fun `a failed refresh keeps the stored program`() = runTest {
        val repository = EventRepository(FakeEventsApi(failure = IOException("offline")), FakeVenuesApi(), dao, refreshMetadataStore)

        assertThrows<IOException> { repository.refresh() }

        coVerify(exactly = 0) { dao.replaceProgram(any(), any(), any()) }
        assertTrue(refreshMetadataStore.markedKeys.isEmpty())
    }

    @Test
    fun `toggling a favourite stores or removes the event id`() = runTest {
        val repository = EventRepository(FakeEventsApi(), FakeVenuesApi(), dao, refreshMetadataStore)
        coEvery { dao.isFavoriteEvent(7) } returns false
        coEvery { dao.isFavoriteEvent(8) } returns true

        repository.toggleFavorite(7)
        repository.toggleFavorite(8)

        coVerify { dao.saveFavoriteEvent(LikedEventCached(eventId = 7)) }
        coVerify { dao.deleteFavoriteEvent(8) }
    }
}
