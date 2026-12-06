package com.lambdadigamma.events.domain

import android.os.Parcelable
import kotlinx.parcelize.Parcelize

/** Which events the timetable shows; the favourites use it without [showOnlyFavorites]. */
@Parcelize
data class EventFilter(
    val venueIds: List<Long> = emptyList(),
    val showOnlyFavorites: Boolean = false,
) : Parcelable {
    val isEmpty: Boolean
        get() = venueIds.isEmpty() && !showOnlyFavorites

    fun toggledVenue(venueId: Long): EventFilter {
        val updatedVenueIds = venueIds.toMutableList().apply {
            if (contains(venueId)) {
                remove(venueId)
            } else {
                add(venueId)
            }
        }.distinct().sorted()

        return copy(venueIds = updatedVenueIds)
    }
}

typealias FavoriteEventsFilter = EventFilter
