package com.lambdadigamma.news.presentation.list

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.lambdadigamma.core.extensions.resultOf
import com.lambdadigamma.core.refresh.RefreshMetadataKey
import com.lambdadigamma.core.refresh.RefreshMetadataStore
import com.lambdadigamma.news.data.NewsRepository
import com.lambdadigamma.news.domain.PageBlock
import com.lambdadigamma.news.domain.hasContent
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.Job
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.receiveAsFlow
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import timber.log.Timber
import javax.inject.Inject

/**
 * The blocks of the news tab's page from Room and the state of their refresh. Nothing is put
 * into the saved state: the page can be large, and Room has it after process death anyway.
 */
@HiltViewModel
class NewsViewModel @Inject constructor(
    private val repository: NewsRepository,
    private val refreshMetadataStore: RefreshMetadataStore,
) : ViewModel() {

    private val refresh = MutableStateFlow(RefreshState())
    private var refreshJob: Job? = null
    private var isForcedRefreshRunning = false

    private val eventChannel = Channel<NewsListEvents>(Channel.BUFFERED)
    val event: Flow<NewsListEvents> = eventChannel.receiveAsFlow()

    val uiState: StateFlow<NewsListUiState> = combine(
        repository.page()
            .map<List<PageBlock>, StoredPage> { StoredPage.Loaded(it) }
            .catch { emit(StoredPage.Failed(it)) },
        refresh,
    ) { stored, refresh ->
        when (stored) {
            is StoredPage.Loaded -> NewsListUiState(
                isRefreshing = refresh.isRefreshing,
                blocks = stored.blocks,
                isError = refresh.error,
            )
            is StoredPage.Failed -> NewsListUiState(isRefreshing = refresh.isRefreshing, isError = stored.throwable)
        }
    }.stateIn(viewModelScope, SharingStarted.Eagerly, NewsListUiState(isLoading = true))

    fun acceptIntent(intent: NewsListIntent) {
        when (intent) {
            is NewsListIntent.RefreshNews -> refreshNews(intent.force)
            is NewsListIntent.ShowPost -> publishEvent(NewsListEvents.ShowNews(intent.id))
            is NewsListIntent.OpenExternalPost -> publishEvent(NewsListEvents.OpenExternalLink(intent.url))
            is NewsListIntent.ShowPage -> publishEvent(NewsListEvents.ShowPage(intent.id, intent.title))
        }
    }

    /**
     * One refresh at a time, so the spinner follows the refresh that is running: a request while
     * one runs is covered by it, except that a forced refresh (pull to refresh) replaces an
     * unforced one, which might answer from the HTTP cache. The spinner is cleared only once the
     * refresh no longer suspends, so no request arrives while it looks idle but is not.
     */
    private fun refreshNews(force: Boolean) {
        val runningJob = refreshJob?.takeIf { it.isActive }
        if (runningJob != null && (isForcedRefreshRunning || !force)) {
            return
        }
        runningJob?.cancel()
        isForcedRefreshRunning = force
        refreshJob = viewModelScope.launch {
            refresh.update { it.copy(isRefreshing = true, error = null) }
            resultOf { repository.refreshPage(force) }
                .onSuccess { refresh.value = RefreshState() }
                .onFailure { throwable ->
                    if (!uiState.value.blocks.hasContent) {
                        refresh.value = RefreshState(error = throwable)
                    } else {
                        val lastSuccessfulRefresh = getLastSuccessfulRefresh()
                        refresh.value = RefreshState()
                        publishEvent(
                            NewsListEvents.ShowRefreshError(
                                throwable = throwable,
                                lastSuccessfulRefresh = lastSuccessfulRefresh,
                            ),
                        )
                    }
                }
        }
    }

    private suspend fun getLastSuccessfulRefresh() =
        resultOf { refreshMetadataStore.getLastSuccessfulRefresh(RefreshMetadataKey.NEWS) }
            .getOrElse { throwable ->
                Timber.w(throwable, "Failed to read news refresh timestamp.")
                null
            }

    private fun publishEvent(event: NewsListEvents) {
        viewModelScope.launch { eventChannel.send(event) }
    }

    private data class RefreshState(val isRefreshing: Boolean = false, val error: Throwable? = null)

    private sealed interface StoredPage {
        data class Loaded(val blocks: List<PageBlock>) : StoredPage
        data class Failed(val throwable: Throwable) : StoredPage
    }
}
