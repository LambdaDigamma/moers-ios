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
import com.lambdadigamma.festival.api.FestivalApi
import io.mockk.coEvery
import io.mockk.every
import io.mockk.verify
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.flowOf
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
        val repository = EventRepository(FakeEventsApi().both(), FakeVenuesApi().both(), dao, refreshMetadataStore)

        repository.refresh(force = false)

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
        val repository = EventRepository(FakeEventsApi(failure = IOException("offline")).both(), FakeVenuesApi().both(), dao, refreshMetadataStore)

        assertThrows<IOException> { repository.refresh(force = false) }

        coVerify(exactly = 0) { dao.replaceProgram(any(), any(), any()) }
        assertTrue(refreshMetadataStore.markedKeys.isEmpty())
    }

    @Test
    fun `only a forced refresh revalidates with the server`() = runTest {
        val cached = FakeEventsApi()
        val revalidating = FakeEventsApi()
        val repository = EventRepository(FestivalApi(cached, revalidating), FakeVenuesApi().both(), dao, refreshMetadataStore)

        repository.refresh(force = false)
        repository.refresh(force = true)

        assertEquals(1, cached.indexRequests)
        assertEquals(1, revalidating.indexRequests)
    }

    @Test
    fun `search matches the normalized, escaped query exactly, as prefix and anywhere`() = runTest {
        every { dao.searchEvents(any(), any(), any()) } returns flowOf(emptyList())
        val repository = EventRepository(FakeEventsApi().both(), FakeVenuesApi().both(), dao, refreshMetadataStore)

        repository.searchEvents("  Straße_50% ").first()

        verify {
            dao.searchEvents(
                exactPattern = "strasse\\_50\\%",
                prefixPattern = "strasse\\_50\\%%",
                containsPattern = "%strasse\\_50\\%%",
            )
        }
    }

    @Test
    fun `an empty search lists all events`() = runTest {
        every { dao.getSearchableEvents() } returns flowOf(emptyList())
        val repository = EventRepository(FakeEventsApi().both(), FakeVenuesApi().both(), dao, refreshMetadataStore)

        repository.searchEvents("   ").first()

        verify { dao.getSearchableEvents() }
        verify(exactly = 0) { dao.searchEvents(any(), any(), any()) }
    }

    @Test
    fun `toggling a favourite stores or removes the event id`() = runTest {
        val repository = EventRepository(FakeEventsApi().both(), FakeVenuesApi().both(), dao, refreshMetadataStore)
        coEvery { dao.isFavoriteEvent(7) } returns false
        coEvery { dao.isFavoriteEvent(8) } returns true

        repository.toggleFavorite(7)
        repository.toggleFavorite(8)

        coVerify { dao.saveFavoriteEvent(LikedEventCached(eventId = 7)) }
        coVerify { dao.deleteFavoriteEvent(8) }
    }
}
