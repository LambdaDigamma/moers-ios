package com.lambdadigamma.events.domain

import com.lambdadigamma.events.presentation.favorites.FavoriteEventsData
import com.lambdadigamma.events.presentation.timetable.TimetableData
import kotlinx.coroutines.flow.Flow

/*
 * The functions the view models get from Hilt (bound to EventRepository in EventModule), so
 * that their tests can replace them. They hold no logic of their own.
 */

fun interface GetTimetableUseCase : () -> Flow<Result<TimetableData>>

fun interface GetFavoriteEventsUseCase : () -> Flow<Result<FavoriteEventsData>>

fun interface SearchEventsUseCase : (String) -> Flow<Result<List<Event>>>

fun interface RefreshEventsUseCase : suspend () -> Result<Unit>
