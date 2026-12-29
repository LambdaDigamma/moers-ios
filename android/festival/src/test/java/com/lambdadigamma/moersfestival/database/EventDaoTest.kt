package com.lambdadigamma.moersfestival.database

import com.lambdadigamma.events.data.EventRepository
import com.lambdadigamma.events.data.local.EventCached
import com.lambdadigamma.events.data.local.EventSearchIndexCached
import com.lambdadigamma.events.data.local.LikedEventCached
import com.lambdadigamma.events.data.local.VenueCached
import com.lambdadigamma.events.data.search.EventSearchTextNormalizer
import com.lambdadigamma.events.data.toDomain
import com.lambdadigamma.pages.content.CachedJson
import com.lambdadigamma.pages.content.Picture
import io.mockk.mockk
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.junit.jupiter.api.AfterEach
import org.junit.jupiter.api.Test
import java.util.Date
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** EventDao and the event search on an in-memory database (bundled SQLite driver on the JVM). */
class EventDaoTest {

    private val database = inMemoryAppDatabase()
    private val dao = database.eventDao()
    private val repository = EventRepository(
        eventsApi = mockk(),
        venuesApi = mockk(),
        dao = dao,
        refreshMetadataStore = mockk(),
    )

    @AfterEach
    fun tearDown() = database.close()

    @Test
    fun `replacing the program replaces events, venues and the search index`() = runBlocking {
        storeProgram(event(1, "Opening", venueId = 10), event(2, "Late Night", venueId = 11))

        storeProgram(event(2, "Late Night Session", venueId = 11), event(3, "Matinee", venueId = 11))

        assertEquals(listOf(2, 3), dao.getEvents().first().map { it.event.id })
        assertEquals(listOf(11L), dao.getVenues().first().map { it.id })
        assertNull(dao.getEventDetail(1).first())
        assertEquals(listOf(2), repository.searchEvents("session").first().map { it.id })
        assertEquals(emptyList(), repository.searchEvents("opening").first())
    }

    @Test
    fun `replacing the program keeps the favourites`() = runBlocking {
        storeProgram(event(1, "Opening", venueId = 10))
        dao.saveFavoriteEvent(LikedEventCached(eventId = 1))
        dao.saveFavoriteEvent(LikedEventCached(eventId = 99))

        storeProgram(event(1, "Opening", venueId = 10))

        assertEquals(listOf(1), dao.getFavoriteEvents().first().map { it.event.id })
        assertTrue(dao.isFavoriteEvent(99))
    }

    @Test
    fun `a venue keeps its picture`() = runBlocking {
        val picture = Picture(
            url = "https://www.moers-festival.de/venue.jpg",
            width = 1200,
            height = 800,
            alt = "The festival hall",
            credits = "Photo: Jane Doe",
        )
        storeProgram(event(1, "Opening", venueId = 10), venueImage = picture)

        assertEquals(picture, dao.getVenue(10).first()?.toDomain()?.image)
        assertEquals(picture, dao.getEvents().first().single().toDomain()?.venue?.image)
    }

    @Test
    fun `search ranks title matches before artist and venue matches`() = runBlocking {
        storeProgram(
            event(1, "Jazz Brunch", venueId = 10, startDate = Date(3_000)),
            event(2, "Late Night", artists = listOf("Jazz Collective"), venueId = 10, startDate = Date(1_000)),
            event(3, "Modern Jazz", venueId = 10, startDate = Date(2_000)),
            event(4, "Morning Session", venueId = 12, startDate = Date(500)),
            event(5, "Jazz", venueId = 10, startDate = Date(4_000)),
            venueNames = mapOf(10L to "Festivalhalle", 12L to "Jazzkeller"),
        )

        assertEquals(listOf(5, 1, 3, 2, 4), repository.searchEvents("jazz").first().map { it.id })
    }

    @Test
    fun `search ignores case and accents and treats wildcards literally`() = runBlocking {
        storeProgram(
            event(1, "Café Größenwahn", venueId = 10),
            event(2, "100% Noise", venueId = 10),
            event(3, "100 Pieces", venueId = 10),
            event(4, "Under_score", venueId = 10),
            event(5, "Underscore", venueId = 10),
        )

        assertEquals(listOf(1), repository.searchEvents("CAFE GROSSEN").first().map { it.id })
        assertEquals(listOf(2), repository.searchEvents("100%").first().map { it.id })
        assertEquals(listOf(4), repository.searchEvents("under_").first().map { it.id })
    }

    @Test
    fun `an empty search lists every event, undated ones last`() = runBlocking {
        storeProgram(
            event(1, "Undated", venueId = 10, startDate = null),
            event(2, "Second", venueId = 10, startDate = Date(2_000)),
            event(3, "First", venueId = 10, startDate = Date(1_000)),
        )

        assertEquals(listOf(3, 2, 1), repository.searchEvents("  ").first().map { it.id })
    }

    private suspend fun storeProgram(
        vararg events: EventCached,
        venueNames: Map<Long, String> = emptyMap(),
        venueImage: Picture? = null,
    ) {
        val venues = events.mapNotNull { it.venueId }.distinct().map { id ->
            venue(id, name = venueNames[id] ?: "Venue $id", image = venueImage)
        }
        val names = venues.associate { it.id to it.name }
        dao.replaceProgram(
            events = events.toList(),
            venues = venues,
            searchIndex = events.map { event ->
                EventSearchIndexCached(
                    eventId = event.id,
                    normalizedName = EventSearchTextNormalizer.normalize(event.title),
                    normalizedArtists = EventSearchTextNormalizer.normalize(
                        CachedJson.decode(CachedJson.strings, event.artists, "artists").orEmpty().joinToString(" "),
                    ),
                    normalizedPlaceName = EventSearchTextNormalizer.normalize(names[event.venueId].orEmpty()),
                )
            },
        )
    }

    private fun event(
        id: Int,
        title: String,
        venueId: Long?,
        artists: List<String> = emptyList(),
        startDate: Date? = Date(id * 1_000L),
    ) = EventCached(
        id = id,
        title = title,
        startDate = startDate,
        endDate = null,
        scheduleDisplay = "DATE_TIME",
        isOpenEnd = false,
        artists = CachedJson.encode(CachedJson.strings, artists),
        venueId = venueId,
        image = null,
        url = null,
        body = CachedJson.encode(CachedJson.body, emptyList()),
    )

    private fun venue(id: Long, name: String, image: Picture?) = VenueCached(
        id = id,
        name = name,
        streetName = null,
        streetNumber = null,
        addressAddition = null,
        postalCode = null,
        postalTown = "Moers",
        latitude = 51.45,
        longitude = 6.62,
        image = image?.let { CachedJson.encode(CachedJson.picture, it) },
    )
}
