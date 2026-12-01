package com.lambdadigamma.events.presentation.venue

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.lambdadigamma.core.extensions.resultOf
import com.lambdadigamma.events.data.EventRepository
import com.lambdadigamma.events.presentation.mapper.toPresentationModel
import dagger.assisted.Assisted
import dagger.assisted.AssistedFactory
import dagger.assisted.AssistedInject
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

/**
 * A venue and its events from the stored program. When the venue is not stored yet, the program
 * is loaded once from the server, as on the event detail; a venue still missing afterwards is
 * not found. A failed load shows its error until the program is stored by any refresh.
 */
@HiltViewModel(assistedFactory = VenueDetailViewModel.Factory::class)
class VenueDetailViewModel @AssistedInject constructor(
    private val eventRepository: EventRepository,
    @param:Assisted private val placeId: Long,
) : ViewModel() {

    private val _uiState = MutableStateFlow(VenueDetailUiState(isLoading = true))
    val uiState = _uiState

    init {
        viewModelScope.launch {
            val refreshError = if (eventRepository.venue(placeId).first() == null) {
                resultOf { eventRepository.refresh(force = true) }.exceptionOrNull()
            } else {
                null
            }
            combine(eventRepository.venue(placeId), eventRepository.eventsAtVenue(placeId)) { venue, events ->
                VenueDetailUiState(
                    isLoading = false,
                    place = venue?.toPresentationModel(),
                    events = events.map { it.toPresentationModel() },
                    isError = refreshError.takeIf { venue == null },
                )
            }
                .catch { throwable -> emit(VenueDetailUiState(isLoading = false, isError = throwable)) }
                .collect { state -> _uiState.update { state } }
        }
    }

    @AssistedFactory
    interface Factory {
        fun create(placeId: Long): VenueDetailViewModel
    }
}
