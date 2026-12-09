package com.lambdadigamma.events.domain

/**
 * Refreshes the program ([force]: revalidate fresh cached responses with the server). Bound to
 * EventRepository in EventModule; a function type so the timetable, map and push handler can
 * be tested without the repository.
 */
fun interface RefreshEventsUseCase : suspend (Boolean) -> Result<Unit>
