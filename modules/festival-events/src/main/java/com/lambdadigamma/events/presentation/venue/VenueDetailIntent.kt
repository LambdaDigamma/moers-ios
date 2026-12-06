package com.lambdadigamma.events.presentation.venue

sealed interface VenueDetailIntent {
    /** Loads the program again after it failed to load. */
    data object Retry : VenueDetailIntent
}
