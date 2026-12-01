package com.lambdadigamma.events.presentation.favorites

import kotlinx.coroutines.flow.Flow

/** The favourites for FavoriteEventsViewModel, bound to EventRepository in EventsModule; a test seam. */
fun interface GetFavoriteEventsUseCase : () -> Flow<Result<FavoriteEventsData>>
