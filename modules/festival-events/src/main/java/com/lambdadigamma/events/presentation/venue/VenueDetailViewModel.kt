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
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch

/**
 * A venue and its events from the stored program. When the venue is not stored yet, the program
 * is loaded from the server, as on the event detail; a venue still missing afterwards is not
 * found. A failed load shows its error with a retry until the program is stored by any refresh.
 */
@HiltViewModel(assistedFactory = VenueDetailViewModel.Factory::class)
class VenueDetailViewModel @AssistedInject constructor(
    private val eventRepository: EventRepository,
    @param:Assisted private val placeId: Long,
) : ViewModel() {

    private val programLoad = MutableStateFlow<ProgramLoad>(ProgramLoad.Loading)

    val uiState: StateFlow<VenueDetailUiState> = combine(
        eventRepository.venue(placeId),
        eventRepository.eventsAtVenue(placeId),
        programLoad,
    ) { venue, events, load ->
        VenueDetailUiState(
            isLoading = venue == null && load == ProgramLoad.Loading,
            place = venue?.toPresentationModel(),
            events = events.map { it.toPresentationModel() },
            isError = (load as? ProgramLoad.Failed)?.throwable?.takeIf { venue == null },
        )
    }
        .catch { throwable -> emit(VenueDetailUiState(isLoading = false, isError = throwable)) }
        .stateIn(viewModelScope, SharingStarted.Eagerly, VenueDetailUiState(isLoading = true))

    init {
        viewModelScope.launch {
            if (eventRepository.venue(placeId).first() == null) {
                loadProgram()
            } else {
                programLoad.value = ProgramLoad.Done
            }
        }
    }

    fun acceptIntent(intent: VenueDetailIntent) {
        when (intent) {
            VenueDetailIntent.Retry -> viewModelScope.launch { loadProgram() }
        }
    }

    private suspend fun loadProgram() {
        programLoad.value = ProgramLoad.Loading
        programLoad.value = resultOf { eventRepository.refresh(force = true) }
            .fold(onSuccess = { ProgramLoad.Done }, onFailure = { ProgramLoad.Failed(it) })
    }

    private sealed interface ProgramLoad {
        data object Loading : ProgramLoad
        data object Done : ProgramLoad
        data class Failed(val throwable: Throwable) : ProgramLoad
    }

    @AssistedFactory
    interface Factory {
        fun create(placeId: Long): VenueDetailViewModel
    }
}
