package com.lambdadigamma.events.presentation.detail

import androidx.lifecycle.SavedStateHandle
import androidx.lifecycle.viewModelScope
import com.lambdadigamma.core.base.BaseViewModel
import com.lambdadigamma.events.data.EventRepository
import com.lambdadigamma.events.presentation.mapper.toPresentationModel
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.emitAll
import kotlinx.coroutines.flow.first
import com.lambdadigamma.core.extensions.resultOf
import kotlinx.coroutines.flow.map
import dagger.assisted.Assisted
import dagger.assisted.AssistedFactory
import dagger.assisted.AssistedInject
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow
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
                isNotFound = false,
                isError = null,
            )
            is EventDetailUiState.PartialState.NotFound -> previousState.copy(
                isLoading = false,
                event = null,
                isNotFound = true,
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
     * program was loaded, or the stored row no longer decodes), the program is loaded once from
     * the server; an event that is still missing afterwards is not found.
     */
    private fun getData(): Flow<EventDetailUiState.PartialState> = flow {
        emit(EventDetailUiState.PartialState.Loading)
        if (repository.eventDetail(eventId).first() == null) {
            val refresh = resultOf { repository.refresh(force = true) }
            refresh.exceptionOrNull()?.let { throwable ->
                emit(EventDetailUiState.PartialState.Error(throwable))
                return@flow
            }
        }
        emitAll(
            repository.eventDetail(eventId).map { detail ->
                if (detail != null) {
                    EventDetailUiState.PartialState.Fetched(detail.toPresentationModel())
                } else {
                    EventDetailUiState.PartialState.NotFound
                }
            }
        )
    }.catch { emit(EventDetailUiState.PartialState.Error(it)) }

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
