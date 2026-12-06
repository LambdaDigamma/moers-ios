package com.lambdadigamma.events.presentation.mapper

import com.lambdadigamma.core.geo.Point
import com.lambdadigamma.events.domain.Event
import com.lambdadigamma.events.domain.EventDetail
import com.lambdadigamma.events.domain.Venue
import com.lambdadigamma.events.domain.festivalday.FestivalDay
import com.lambdadigamma.events.presentation.EventDisplayable
import com.lambdadigamma.events.presentation.detail.EventDetailDisplayable
import com.lambdadigamma.events.presentation.detail.PlaceDisplayable
import com.lambdadigamma.events.presentation.favorites.FavoriteEventsData
import com.lambdadigamma.events.presentation.favorites.FavoriteEventsSection
import com.lambdadigamma.events.presentation.timetable.TimetableData
import com.lambdadigamma.events.presentation.timetable.TimetableSection

fun Event.toPresentationModel() = EventDisplayable(
    id = id,
    name = title,
    startDate = startDate,
    endDate = endDate,
    isOpenEnd = isOpenEnd,
    scheduleDisplayMode = scheduleDisplay,
    place = venue?.toPresentationModel(),
    isFavorite = isFavorite,
)

fun EventDetail.toPresentationModel() = EventDetailDisplayable(
    id = event.id,
    title = event.title,
    startDate = event.startDate,
    endDate = event.endDate,
    artists = event.artists,
    image = event.image,
    body = body,
    place = event.venue?.toPresentationModel(),
    isOpenEnd = event.isOpenEnd,
    scheduleDisplayMode = event.scheduleDisplay,
    isFavorite = event.isFavorite,
)

fun Venue.toPresentationModel() = PlaceDisplayable(
    id = id,
    name = name,
    point = Point(latitude, longitude),
    addressLine1 = addressLine1,
    addressLine2 = addressLine2,
    image = image,
)

/** The timetable: events grouped by festival day, undated events last. */
fun List<Event>.toTimetableData() = TimetableData(
    sections = FestivalDay.sectionsFor(this) { it.startDate }.map { section ->
        TimetableSection(
            range = section.range,
            events = section.items.map { it.toPresentationModel() },
            isUndated = section.isUndated,
        )
    },
    currentIndex = 0,
)

fun List<Event>.toFavoriteEventsData() = FavoriteEventsData(
    sections = FestivalDay.sectionsFor(this) { it.startDate }.map { section ->
        FavoriteEventsSection(
            range = section.range,
            events = section.items.map { it.toPresentationModel() },
            isUndated = section.isUndated,
        )
    },
    currentIndex = 0,
)
