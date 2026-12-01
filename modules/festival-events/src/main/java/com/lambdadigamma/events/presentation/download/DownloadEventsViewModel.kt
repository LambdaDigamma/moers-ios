package com.lambdadigamma.events.presentation.download

import android.content.Context
import androidx.lifecycle.SavedStateHandle
import coil3.SingletonImageLoader
import com.lambdadigamma.core.base.BaseViewModel
import com.lambdadigamma.events.data.EventRepository
import com.lambdadigamma.medialibrary.prefetchToDisk
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.map
import dagger.hilt.android.qualifiers.ApplicationContext
import com.lambdadigamma.events.presentation.timetable.TimetableEvents
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.onStart
import javax.inject.Inject

@HiltViewModel
class DownloadEventsViewModel @Inject constructor(
    private val repository: EventRepository,
    @param:ApplicationContext private val context: Context,
    savedStateHandle: SavedStateHandle,
    eventsInitialState: DownloadEventsUiState,
): BaseViewModel<DownloadEventsUiState, DownloadEventsUiState.PartialState, TimetableEvents, DownloadEventsIntent>(
    savedStateHandle = savedStateHandle,
    initialState = eventsInitialState,
) {

    init {
        acceptIntent(DownloadEventsIntent.GetEvents)
    }

    override fun mapIntents(intent: DownloadEventsIntent): Flow<DownloadEventsUiState.PartialState> {

        return when (intent) {
            is DownloadEventsIntent.GetEvents -> getEvents()
            is DownloadEventsIntent.RefreshEvents -> refreshEvents()
            is DownloadEventsIntent.DownloadContent -> downloadEvents(
                includeContent = intent.includeContent,
                includeMedia = intent.includeMedia,
            )
        }

    }

    override fun reduceUiState(
        previousState: DownloadEventsUiState,
        partialState: DownloadEventsUiState.PartialState
    ): DownloadEventsUiState = when (partialState) {
        is DownloadEventsUiState.PartialState.Loading -> previousState.copy(
            isLoading = true,
            isError = null,
        )
        is DownloadEventsUiState.PartialState.Fetched -> previousState.copy(
            isLoading = false,
            events = partialState.events,
            isError = null,
        )
        is DownloadEventsUiState.PartialState.Error -> previousState.copy(
            isLoading = false,
            isError = partialState.throwable,
        )
    }

    private fun getEvents(): Flow<DownloadEventsUiState.PartialState> = repository.eventDetails()
        .map<_, DownloadEventsUiState.PartialState> { events ->
            DownloadEventsUiState.PartialState.Fetched(events = events.map { it.toDownloadDisplayable() })
        }
        .onStart { emit(DownloadEventsUiState.PartialState.Loading) }
        .catch { emit(DownloadEventsUiState.PartialState.Error(it)) }

    private fun refreshEvents(): Flow<DownloadEventsUiState.PartialState> = flow {
        refresh()?.let { emit(DownloadEventsUiState.PartialState.Error(it)) }
    }

    /** Events come with their bodies, so downloading the content is a refresh of the program. */
    private fun downloadEvents(
        includeContent: Boolean,
        includeMedia: Boolean,
    ): Flow<DownloadEventsUiState.PartialState> = flow {
        if (includeContent) {
            refresh()?.let {
                emit(DownloadEventsUiState.PartialState.Error(it))
                return@flow
            }
        }

        val events = repository.eventDetails().first()
        val mediaDownloadedEventIds = if (includeMedia) {
            val imageLoader = SingletonImageLoader.get(context)
            events
                .filter { event ->
                    event.downloadMediaUrls()
                        .onEach { url -> prefetchToDisk(image = url, context = context, imageLoader = imageLoader) }
                        .isNotEmpty()
                }
                .map { event -> event.event.id }
                .toSet()
        } else {
            emptySet()
        }

        emit(
            DownloadEventsUiState.PartialState.Fetched(
                events = events.map { event -> event.toDownloadDisplayable(mediaDownloadedEventIds) },
            ),
        )
    }

    private suspend fun refresh(): Exception? = try {
        repository.refresh()
        null
    } catch (cancellation: CancellationException) {
        throw cancellation
    } catch (throwable: Exception) {
        throwable
    }
}
