package com.lambdadigamma.moersfestival

import com.lambdadigamma.events.data.local.EventDetailRowCached
import com.lambdadigamma.events.data.toDomain
import com.lambdadigamma.events.data.toRow
import com.lambdadigamma.events.presentation.mapper.toPresentationModel
import com.lambdadigamma.events.presentation.mapper.toTimetableData
import com.lambdadigamma.festival.api.FestivalJson
import com.lambdadigamma.festival.api.generated.models.FestivalV2EventsIndex200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2VenuesIndex200Response
import com.lambdadigamma.pages.content.Picture
import org.json.JSONObject
import java.io.File

/** Use the production API and presentation mappers without writing to the app database. */
internal class FestivalFixtures(directory: File) {
    private val selection = JSONObject(directory.resolve("selection.json").readText())
    private val eventId = selection.getInt("event_id")
    private val venueId = selection.getLong("venue_id")
    private val venues = FestivalJson.decodeFromString<FestivalV2VenuesIndex200Response>(
        directory.resolve("venues.json").readText(),
    ).data.map { it.toRow() }.associateBy { it.id }

    val mapVenues = venues.values.mapNotNull { it.toDomain() }

    private val details = FestivalJson.decodeFromString<FestivalV2EventsIndex200Response>(
        directory.resolve("events.json").readText(),
    ).data.map {
        val row = it.toRow()
        val cached = EventDetailRowCached(row, venues[row.venueId], isLiked = row.id == eventId)
        requireNotNull(cached.toDomain()) { "Invalid event ${row.id}" }
    }
    private val events = details.map { it.event }.sortedBy { it.startDate }

    val timetable = events.toTimetableData().copy(
        currentIndex = selection.getInt("day_index"),
        hasAnyEvents = events.isNotEmpty(),
    )
    val detail = details.single { it.event.id == eventId }.toPresentationModel().copy(
        image = Picture(directory.resolve("hero.jpg").toURI().toString()),
    )
    val venue = requireNotNull(venues.getValue(venueId).toDomain()).toPresentationModel().copy(
        image = null,
    )
    val venueEvents = events.filter { it.venue?.id == venueId }.map { it.toPresentationModel() }

    init {
        require(timetable.currentIndex in timetable.sections.indices) { "Invalid festival day" }
        require(venueEvents.isNotEmpty()) { "No events at venue $venueId" }
    }
}
