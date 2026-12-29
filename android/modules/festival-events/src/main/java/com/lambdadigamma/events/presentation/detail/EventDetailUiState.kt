package com.lambdadigamma.events.presentation.detail

import android.os.Parcelable
import androidx.compose.runtime.Immutable
import kotlinx.parcelize.Parcelize

@Immutable
@Parcelize
data class EventDetailUiState(
    val isLoading: Boolean = false,
    val event: EventDetailDisplayable? = null,
    /** The event is not in the program, even after loading the program from the server. */
    val isNotFound: Boolean = false,
    val isError: Throwable? = null,
) : Parcelable {

    sealed class PartialState {
        data object Loading : PartialState()

        data class Fetched(val event: EventDetailDisplayable) : PartialState()

        data object NotFound : PartialState()

        data class Error(val throwable: Throwable) : PartialState()
    }
}
