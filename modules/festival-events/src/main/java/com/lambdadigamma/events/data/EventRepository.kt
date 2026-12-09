package com.lambdadigamma.events.data

import com.lambdadigamma.core.extensions.resultOf
import com.lambdadigamma.core.refresh.RefreshMetadataKey
import com.lambdadigamma.core.refresh.RefreshMetadataStore
import com.lambdadigamma.events.data.local.EventDao
import com.lambdadigamma.events.data.local.LikedEventCached
import com.lambdadigamma.events.data.search.EventSearchTextNormalizer
import com.lambdadigamma.events.data.search.SqlLikeEscaper
import com.lambdadigamma.events.domain.Event
import com.lambdadigamma.events.domain.EventDetail
import com.lambdadigamma.events.domain.Venue
import com.lambdadigamma.festival.api.FestivalApi
import com.lambdadigamma.festival.api.generated.apis.EventsApi
import com.lambdadigamma.festival.api.generated.apis.VenuesApi
import com.lambdadigamma.festival.api.requireBody
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * The festival program: events and venues, read from Room and refreshed together from
 * `v2/festival/events` and `v2/festival/venues`. Favourites stay on the device.
 */
@Singleton
class EventRepository @Inject constructor(
    private val eventsApi: FestivalApi<EventsApi>,
    private val venuesApi: FestivalApi<VenuesApi>,
    private val dao: EventDao,
    private val refreshMetadataStore: RefreshMetadataStore,
) {

    fun events(): Flow<List<Event>> = dao.getEvents().map { rows -> rows.mapNotNull { it.toDomain() } }

    fun favoriteEvents(): Flow<List<Event>> = dao.getFavoriteEvents().map { rows -> rows.mapNotNull { it.toDomain() } }

    /** All events with their bodies, for the offline download. */
    fun eventDetails(): Flow<List<EventDetail>> = dao.getEventDetails().map { rows -> rows.mapNotNull { it.toDomain() } }

    fun eventDetail(eventId: Int): Flow<EventDetail?> = dao.getEventDetail(eventId).map { it?.toDomain() }

    fun eventsAtVenue(venueId: Long): Flow<List<Event>> =
        dao.getEventsAtVenue(venueId).map { rows -> rows.mapNotNull { it.toDomain() } }

    fun venues(): Flow<List<Venue>> = dao.getVenues().map { rows -> rows.mapNotNull { it.toDomain() } }

    fun venue(venueId: Long): Flow<Venue?> = dao.getVenue(venueId).map { it?.toDomain() }

    fun searchEvents(query: String): Flow<List<Event>> {
        val normalizedQuery = EventSearchTextNormalizer.normalize(query)
        val rows = if (normalizedQuery.isEmpty()) {
            dao.getSearchableEvents()
        } else {
            val escapedQuery = SqlLikeEscaper.escape(normalizedQuery)
            dao.searchEvents(
                exactPattern = escapedQuery,
                prefixPattern = "$escapedQuery%",
                containsPattern = "%$escapedQuery%",
            )
        }
        return rows.map { events -> events.mapNotNull { it.toDomain() } }
    }

    /**
     * Loads all events with their bodies and all venues, and replaces the stored program.
     * [force] asks the server even when the cached responses are still fresh (pull to refresh,
     * a push asking to refresh, an event or venue that is not stored).
     */
    suspend fun refresh(force: Boolean) {
        val (events, venues) = coroutineScope {
            val events = async { eventsApi.forRefresh(force).festivalV2EventsIndex().requireBody().data }
            val venues = async { venuesApi.forRefresh(force).festivalV2VenuesIndex().requireBody().data }
            events.await() to venues.await()
        }
        val venueNames = venues.associate { it.id to it.name }
        dao.replaceProgram(
            events = events.map { it.toRow() },
            venues = venues.map { it.toRow() },
            searchIndex = events.map { it.toSearchIndexRow(venueNames[it.venueId]) },
        )
        resultOf { refreshMetadataStore.markSuccessfulRefresh(RefreshMetadataKey.TIMETABLE) }
            .onFailure { Timber.w(it, "Failed to store timetable refresh timestamp.") }
    }

    suspend fun toggleFavorite(eventId: Int) {
        if (dao.isFavoriteEvent(eventId)) {
            dao.deleteFavoriteEvent(eventId)
        } else {
            dao.saveFavoriteEvent(LikedEventCached(eventId = eventId))
        }
    }
}
