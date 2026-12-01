package com.lambdadigamma.events.presentation.detail

import androidx.lifecycle.SavedStateHandle
import androidx.lifecycle.viewModelScope
import com.lambdadigamma.core.base.BaseViewModel
import com.lambdadigamma.events.data.EventRepository
import com.lambdadigamma.events.presentation.mapper.toPresentationModel
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.merge
import dagger.assisted.Assisted
import dagger.assisted.AssistedFactory
import dagger.assisted.AssistedInject
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.onStart
import kotlinx.coroutines.launch

@HiltViewModel(assistedFactory = EventDetailViewModel.Factory::class)
class EventDetailViewModel @AssistedInject constructor(
    private val repository: EventRepository,
    savedStateHandle: SavedStateHandle,
    @param:Assisted private val eventId: Int,
    eventDetailInitialState: EventDetailUiState,
): BaseViewModel<EventDetailUiState, EventDetailUiState.PartialState, EventDetailEvents, EventDetailIntent>(
    savedStateHandle = savedStateHandle,
    initialState = eventDetailInitialState,
) {

    init {
        acceptIntent(EventDetailIntent.GetData)
    }

    override fun mapIntents(intent: EventDetailIntent): Flow<EventDetailUiState.PartialState> {
        return when (intent) {
            is EventDetailIntent.GetData -> getData()
            else -> {
                flow { }
            }
        }
    }

    override fun reduceUiState(
        previousState: EventDetailUiState,
        partialState: EventDetailUiState.PartialState
    ): EventDetailUiState {
        return when (partialState) {
            is EventDetailUiState.PartialState.Loading -> previousState.copy(
                isLoading = true,
                isError = null,
            )
            is EventDetailUiState.PartialState.Fetched -> previousState.copy(
                isLoading = false,
                event = partialState.event,
                isError = null,
            )
            is EventDetailUiState.PartialState.Error -> previousState.copy(
                isLoading = false,
                isError = partialState.throwable,
            )
        }
    }

    // Actions

    /**
     * The stored event. When it is not stored (e.g. opened from a notification before the
     * first refresh), the program is loaded once; without a connection that ends in an error.
     */
    private fun getData(): Flow<EventDetailUiState.PartialState> = merge(
        repository.eventDetail(eventId)
            .map { detail ->
                if (detail != null) {
                    EventDetailUiState.PartialState.Fetched(detail.toPresentationModel())
                } else {
                    EventDetailUiState.PartialState.Loading
                }
            }
            .onStart { emit(EventDetailUiState.PartialState.Loading) }
            .catch { emit(EventDetailUiState.PartialState.Error(it)) },
        flow {
            if (repository.eventDetail(eventId).first() == null) {
                try {
                    repository.refresh()
                } catch (cancellation: CancellationException) {
                    throw cancellation
                } catch (throwable: Exception) {
                    emit(EventDetailUiState.PartialState.Error(throwable))
                }
            }
        },
    )

    fun toggleFavorite() {

        viewModelScope.launch {
            repository.toggleFavorite(eventId)
        }

    }

    @AssistedFactory
    interface Factory {
        fun create(eventId: Int): EventDetailViewModel
    }

}
