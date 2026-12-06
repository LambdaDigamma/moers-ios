package com.lambdadigamma.events.presentation.timetable

import kotlinx.coroutines.flow.Flow

/** The timetable for TimetableViewModel, bound to EventRepository in EventsModule; a test seam. */
fun interface GetTimetableUseCase : () -> Flow<Result<TimetableData>>
