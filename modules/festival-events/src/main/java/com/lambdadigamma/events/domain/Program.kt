package com.lambdadigamma.events.domain

import com.lambdadigamma.pages.content.BodyBlock
import com.lambdadigamma.pages.content.Picture
import java.util.Date

/** What of an event's start date to show. */
enum class ScheduleDisplayMode {
    HIDDEN,
    DATE,
    DATE_TIME;

    val showsDateComponent: Boolean get() = this != HIDDEN

    val showsTimeComponent: Boolean get() = this == DATE_TIME
}

/** A concert, performance or other event of the festival. */
data class Event(
    val id: Int,
    val title: String,
    val startDate: Date?,
    val endDate: Date?,
    val scheduleDisplay: ScheduleDisplayMode,
    /** The end date is only an estimate. */
    val isOpenEnd: Boolean,
    val artists: List<String>,
    val venue: Venue?,
    val image: Picture?,
    /** The page of the event on the festival website. */
    val url: String?,
    val isFavorite: Boolean,
)

/** An event with its body. */
data class EventDetail(
    val event: Event,
    val body: List<BodyBlock>,
)

/** A place where festival events happen. */
data class Venue(
    val id: Long,
    val name: String,
    val streetName: String?,
    val streetNumber: String?,
    val addressAddition: String?,
    val postalCode: String?,
    val postalTown: String?,
    val latitude: Double,
    val longitude: Double,
    val image: Picture?,
) {
    val addressLine1: String
        get() = listOfNotNull(streetName, streetNumber).joinToString(" ").trim()

    val addressLine2: String
        get() = listOfNotNull(postalCode, postalTown).joinToString(" ").trim()
}
