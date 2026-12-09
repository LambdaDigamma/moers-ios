package com.lambdadigamma.events.presentation.timetable

sealed class TimetableIntent {
    object GetEvents : TimetableIntent()
    /** [force]: the user asked, so fresh cached responses are revalidated with the server. */
    data class RefreshEvents(val force: Boolean) : TimetableIntent()

    data class SelectedSection(val section: Int) : TimetableIntent()

    data class EventClicked(val id: Int) : TimetableIntent()

    data object ShowFilters : TimetableIntent()

    data object HideFilters : TimetableIntent()

    data object ClearFilter : TimetableIntent()

    data object ToggleFavoriteFilter : TimetableIntent()

    data class ToggleVenueFilter(val venueId: Long) : TimetableIntent()

    data object SelectAllVenues : TimetableIntent()

    data object DeselectAllVenues : TimetableIntent()
}
