package com.lambdadigamma.news.presentation.page

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.lambdadigamma.core.extensions.resultOf
import com.lambdadigamma.news.data.NewsRepository
import dagger.assisted.Assisted
import dagger.assisted.AssistedFactory
import dagger.assisted.AssistedInject
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

/**
 * A page a banner leads to, loaded from the API (the HTTP cache keeps a copy) and not stored in
 * Room. A failed reload keeps the page that is shown.
 */
@HiltViewModel(assistedFactory = PageViewModel.Factory::class)
class PageViewModel @AssistedInject constructor(
    private val repository: NewsRepository,
    @param:Assisted private val pageId: String,
) : ViewModel() {

    private val state = MutableStateFlow(PageUiState(isLoading = true))
    val uiState: StateFlow<PageUiState> = state.asStateFlow()

    private var loadJob: Job? = null

    init {
        load(force = false)
    }

    fun acceptIntent(intent: PageIntent) {
        when (intent) {
            PageIntent.Refresh -> load(force = true)
        }
    }

    private fun load(force: Boolean) {
        loadJob?.cancel()
        loadJob = viewModelScope.launch {
            state.update { it.copy(isLoading = it.page == null, isRefreshing = it.page != null, error = null) }
            resultOf { repository.loadPage(pageId, force) }
                .onSuccess { page -> state.value = PageUiState(page = page) }
                .onFailure { throwable ->
                    state.update { it.copy(isLoading = false, isRefreshing = false, error = throwable) }
                }
        }
    }

    @AssistedFactory
    interface Factory {
        fun create(pageId: String): PageViewModel
    }
}
