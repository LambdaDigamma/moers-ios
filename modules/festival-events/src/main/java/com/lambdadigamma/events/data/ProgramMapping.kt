@file:OptIn(kotlin.time.ExperimentalTime::class)

package com.lambdadigamma.events.data

import com.lambdadigamma.events.data.local.EventCached
import com.lambdadigamma.events.data.local.EventDetailRowCached
import com.lambdadigamma.events.data.local.EventRowCached
import com.lambdadigamma.events.data.local.EventSearchIndexCached
import com.lambdadigamma.events.data.local.EventSummaryCached
import com.lambdadigamma.events.data.local.VenueCached
import com.lambdadigamma.events.data.search.EventSearchTextNormalizer
import com.lambdadigamma.events.domain.Event
import com.lambdadigamma.events.domain.EventDetail
import com.lambdadigamma.events.domain.ScheduleDisplayMode
import com.lambdadigamma.events.domain.Venue
import com.lambdadigamma.pages.content.toBody
import com.lambdadigamma.pages.content.toPicture
import java.util.Date
import com.lambdadigamma.festival.api.generated.models.Event as EventDto
import com.lambdadigamma.festival.api.generated.models.Venue as VenueDto

// API -> Room (events and venues are only read back from Room)

fun EventDto.toRow() = EventCached(
    id = id,
    title = title,
    startDate = startDate?.let { Date(it.toEpochMilliseconds()) },
    endDate = endDate?.let { Date(it.toEpochMilliseconds()) },
    scheduleDisplay = scheduleDisplay.toDomain().name,
    isOpenEnd = openEnd,
    artists = artists,
    venueId = venueId?.toLong(),
    image = image?.toPicture(),
    url = url,
    body = body.toBody(),
)

fun EventDto.ScheduleDisplay.toDomain(): ScheduleDisplayMode = when (this) {
    EventDto.ScheduleDisplay.hidden -> ScheduleDisplayMode.HIDDEN
    EventDto.ScheduleDisplay.date -> ScheduleDisplayMode.DATE
    EventDto.ScheduleDisplay.date_time, EventDto.ScheduleDisplay.unknown_default_open_api -> ScheduleDisplayMode.DATE_TIME
}

fun VenueDto.toRow() = VenueCached(
    id = id.toLong(),
    name = name,
    streetName = streetName,
    streetNumber = streetNumber,
    addressAddition = addressAddition,
    postalCode = postalCode,
    postalTown = postalTown,
    latitude = coordinate.latitude,
    longitude = coordinate.longitude,
    image = image?.toPicture(),
)

/** The search row of an event: its title, artists and venue name, normalized. */
fun EventDto.toSearchIndexRow(venueName: String?) = EventSearchIndexCached(
    eventId = id,
    normalizedName = EventSearchTextNormalizer.normalize(title),
    normalizedArtists = EventSearchTextNormalizer.normalize(artists.joinToString(" ")),
    normalizedPlaceName = EventSearchTextNormalizer.normalize(venueName.orEmpty()),
)

// Room -> domain

fun EventRowCached.toDomain(): Event = event.toDomain(venue = venue?.toDomain(), isFavorite = isLiked)

fun EventDetailRowCached.toDomain() = EventDetail(
    event = EventSummaryCached(
        id = event.id,
        title = event.title,
        startDate = event.startDate,
        endDate = event.endDate,
        scheduleDisplay = event.scheduleDisplay,
        isOpenEnd = event.isOpenEnd,
        artists = event.artists,
        venueId = event.venueId,
        image = event.image,
        url = event.url,
    ).toDomain(venue = venue?.toDomain(), isFavorite = isLiked),
    body = event.body,
)

private fun EventSummaryCached.toDomain(venue: Venue?, isFavorite: Boolean) = Event(
    id = id,
    title = title,
    startDate = startDate,
    endDate = endDate,
    scheduleDisplay = ScheduleDisplayMode.entries.firstOrNull { it.name == scheduleDisplay }
        ?: ScheduleDisplayMode.DATE_TIME,
    isOpenEnd = isOpenEnd,
    artists = artists,
    venue = venue,
    image = image,
    url = url,
    isFavorite = isFavorite,
)

fun VenueCached.toDomain() = Venue(
    id = id,
    name = name,
    streetName = streetName,
    streetNumber = streetNumber,
    addressAddition = addressAddition,
    postalCode = postalCode,
    postalTown = postalTown,
    latitude = latitude,
    longitude = longitude,
    image = image,
)
