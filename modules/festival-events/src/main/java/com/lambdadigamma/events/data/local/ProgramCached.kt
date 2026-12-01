package com.lambdadigamma.events.data.local

import androidx.room.ColumnInfo
import androidx.room.Embedded
import androidx.room.Entity
import androidx.room.ForeignKey
import androidx.room.Index
import androidx.room.PrimaryKey
import androidx.room.Relation
import java.util.Date

/**
 * An event. `scheduleDisplay` holds an enum name; `artists`, `image` and `body` hold JSON of the
 * app's own types: a cache format, see [com.lambdadigamma.pages.content.CachedJson].
 */
@Entity(tableName = "events")
data class EventCached(
    @PrimaryKey val id: Int,
    val title: String,
    val startDate: Date?,
    val endDate: Date?,
    val scheduleDisplay: String,
    val isOpenEnd: Boolean,
    val artists: String,
    val venueId: Long?,
    val image: String?,
    val url: String?,
    val body: String,
)

/** A row of [EventCached] without its body, for lists. */
data class EventSummaryCached(
    val id: Int,
    val title: String,
    val startDate: Date?,
    val endDate: Date?,
    val scheduleDisplay: String,
    val isOpenEnd: Boolean,
    val artists: String,
    val venueId: Long?,
    val image: String?,
    val url: String?,
)

/** A venue; `image` holds JSON of a Picture (cache format, see CachedJson). */
@Entity(tableName = "venues")
data class VenueCached(
    @PrimaryKey val id: Long,
    val name: String,
    val streetName: String?,
    val streetNumber: String?,
    val addressAddition: String?,
    val postalCode: String?,
    val postalTown: String?,
    val latitude: Double,
    val longitude: Double,
    val image: String?,
)

/** The user's favourites, by event id. The ids are stable across API versions. */
@Entity(
    tableName = "liked_events",
    indices = [Index(value = ["eventId"], unique = true)],
)
data class LikedEventCached(
    @PrimaryKey(autoGenerate = true)
    val id: Int? = null,
    val eventId: Int,
)

@Entity(
    tableName = "event_search_index",
    foreignKeys = [
        ForeignKey(
            entity = EventCached::class,
            parentColumns = ["id"],
            childColumns = ["eventId"],
            onDelete = ForeignKey.CASCADE,
        ),
    ],
    indices = [
        Index(value = ["normalizedName"]),
        Index(value = ["normalizedArtists"]),
        Index(value = ["normalizedPlaceName"]),
    ],
)
data class EventSearchIndexCached(
    @PrimaryKey val eventId: Int,
    val normalizedName: String,
    val normalizedArtists: String,
    val normalizedPlaceName: String,
)

data class EventRowCached(
    @Embedded val event: EventSummaryCached,
    @Relation(parentColumn = "venueId", entityColumn = "id")
    val venue: VenueCached?,
    @ColumnInfo(name = "isLiked")
    val isLiked: Boolean,
)

data class EventDetailRowCached(
    @Embedded val event: EventCached,
    @Relation(parentColumn = "venueId", entityColumn = "id")
    val venue: VenueCached?,
    @ColumnInfo(name = "isLiked")
    val isLiked: Boolean,
)
