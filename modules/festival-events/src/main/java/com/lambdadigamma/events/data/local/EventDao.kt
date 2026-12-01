package com.lambdadigamma.events.data.local

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Transaction
import androidx.room.Upsert
import kotlinx.coroutines.flow.Flow

private const val EVENT_COLUMNS = """
    events.id, events.title, events.startDate, events.endDate, events.scheduleDisplay,
    events.isOpenEnd, events.artists, events.venueId, events.image, events.url,
    CASE WHEN liked_events.eventId IS NOT NULL THEN 1 ELSE 0 END AS isLiked
"""

@Dao
interface EventDao {

    @Transaction
    @Query("SELECT $EVENT_COLUMNS FROM events LEFT JOIN liked_events ON events.id = liked_events.eventId ORDER BY events.startDate ASC")
    fun getEvents(): Flow<List<EventRowCached>>

    @Transaction
    @Query(
        "SELECT events.*, CASE WHEN liked_events.eventId IS NOT NULL THEN 1 ELSE 0 END AS isLiked " +
            "FROM events LEFT JOIN liked_events ON events.id = liked_events.eventId WHERE events.id = :id"
    )
    fun getEventDetail(id: Int): Flow<EventDetailRowCached?>

    @Transaction
    @Query(
        "SELECT events.*, CASE WHEN liked_events.eventId IS NOT NULL THEN 1 ELSE 0 END AS isLiked " +
            "FROM events LEFT JOIN liked_events ON events.id = liked_events.eventId ORDER BY events.startDate ASC"
    )
    fun getEventDetails(): Flow<List<EventDetailRowCached>>

    @Transaction
    @Query("SELECT $EVENT_COLUMNS FROM events LEFT JOIN liked_events ON events.id = liked_events.eventId WHERE events.venueId = :venueId ORDER BY events.startDate ASC")
    fun getEventsAtVenue(venueId: Long): Flow<List<EventRowCached>>

    @Transaction
    @Query("SELECT $EVENT_COLUMNS FROM events INNER JOIN liked_events ON events.id = liked_events.eventId ORDER BY events.startDate ASC")
    fun getFavoriteEvents(): Flow<List<EventRowCached>>

    @Transaction
    @Query(
        """
        SELECT $EVENT_COLUMNS
        FROM events
        LEFT JOIN liked_events ON events.id = liked_events.eventId
        ORDER BY
            events.startDate IS NULL ASC,
            events.startDate ASC,
            events.title COLLATE NOCASE ASC
        """
    )
    fun getSearchableEvents(): Flow<List<EventRowCached>>

    @Transaction
    @Query(
        """
        SELECT $EVENT_COLUMNS
        FROM events
        INNER JOIN event_search_index ON event_search_index.eventId = events.id
        LEFT JOIN liked_events ON events.id = liked_events.eventId
        WHERE event_search_index.normalizedName LIKE :containsPattern ESCAPE '\'
            OR event_search_index.normalizedArtists LIKE :containsPattern ESCAPE '\'
            OR event_search_index.normalizedPlaceName LIKE :containsPattern ESCAPE '\'
        ORDER BY
            CASE
                WHEN event_search_index.normalizedName LIKE :exactPattern ESCAPE '\' THEN 0
                WHEN event_search_index.normalizedName LIKE :prefixPattern ESCAPE '\' THEN 1
                WHEN event_search_index.normalizedName LIKE :containsPattern ESCAPE '\' THEN 2
                WHEN event_search_index.normalizedArtists LIKE :exactPattern ESCAPE '\' THEN 3
                WHEN event_search_index.normalizedArtists LIKE :prefixPattern ESCAPE '\' THEN 4
                WHEN event_search_index.normalizedArtists LIKE :containsPattern ESCAPE '\' THEN 5
                WHEN event_search_index.normalizedPlaceName LIKE :exactPattern ESCAPE '\' THEN 6
                WHEN event_search_index.normalizedPlaceName LIKE :prefixPattern ESCAPE '\' THEN 7
                WHEN event_search_index.normalizedPlaceName LIKE :containsPattern ESCAPE '\' THEN 8
                ELSE 9
            END ASC,
            events.startDate IS NULL ASC,
            events.startDate ASC,
            events.title COLLATE NOCASE ASC
        """
    )
    fun searchEvents(
        exactPattern: String,
        prefixPattern: String,
        containsPattern: String,
    ): Flow<List<EventRowCached>>

    @Query("SELECT * FROM venues ORDER BY name COLLATE NOCASE ASC")
    fun getVenues(): Flow<List<VenueCached>>

    @Query("SELECT * FROM venues WHERE id = :id LIMIT 1")
    fun getVenue(id: Long): Flow<VenueCached?>

    /** Replaces the program: events, their venues and the search index, in one transaction. */
    @Transaction
    suspend fun replaceProgram(
        events: List<EventCached>,
        venues: List<VenueCached>,
        searchIndex: List<EventSearchIndexCached>,
    ) {
        deleteEvents()
        deleteVenues()
        insertVenues(venues)
        insertEvents(events)
        insertSearchIndex(searchIndex)
    }

    @Insert
    suspend fun insertEvents(events: List<EventCached>)

    @Insert
    suspend fun insertVenues(venues: List<VenueCached>)

    @Insert
    suspend fun insertSearchIndex(searchIndex: List<EventSearchIndexCached>)

    @Upsert
    suspend fun upsertEvent(event: EventCached)

    @Query("DELETE FROM events")
    suspend fun deleteEvents()

    @Query("DELETE FROM venues")
    suspend fun deleteVenues()

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    suspend fun saveFavoriteEvent(favoriteEvent: LikedEventCached)

    @Query("DELETE FROM liked_events WHERE eventId = :eventId")
    suspend fun deleteFavoriteEvent(eventId: Int)

    @Query("SELECT EXISTS(SELECT 1 FROM liked_events WHERE eventId = :eventId)")
    suspend fun isFavoriteEvent(eventId: Int): Boolean
}
