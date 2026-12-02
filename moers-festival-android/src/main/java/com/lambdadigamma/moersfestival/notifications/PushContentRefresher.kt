package com.lambdadigamma.moersfestival.notifications

import com.lambdadigamma.core.di.IoScope
import com.lambdadigamma.events.domain.RefreshEventsUseCase
import com.lambdadigamma.map.domain.usecase.RefreshFestivalMapUseCase
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.launch
import timber.log.Timber
import javax.inject.Inject

/**
 * Refreshes what a push names in `refresh_content`, revalidating with the server. Runs in the
 * application's I/O scope, so the FCM thread is not blocked while the program or map loads.
 */
class PushContentRefresher @Inject constructor(
    private val refreshEventsUseCase: RefreshEventsUseCase,
    private val refreshFestivalMapUseCase: RefreshFestivalMapUseCase,
    @param:IoScope private val scope: CoroutineScope,
) {

    /** The started refresh, or null when [refreshContent] names nothing the app refreshes. */
    fun refresh(refreshContent: String?): Job? = when (refreshContent) {
        "events" -> scope.launch {
            refreshEventsUseCase(true)
                .onFailure { Timber.w(it, "Failed to refresh events after push notification.") }
        }
        "maps" -> scope.launch {
            refreshFestivalMapUseCase(true)
                .onFailure { Timber.w(it, "Failed to refresh map data after push notification.") }
        }
        else -> null
    }
}
