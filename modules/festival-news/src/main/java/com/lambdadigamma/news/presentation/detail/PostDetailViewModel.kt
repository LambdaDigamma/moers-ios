package com.lambdadigamma.news.presentation.detail

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.lambdadigamma.core.extensions.resultOf
import com.lambdadigamma.news.data.NewsRepository
import dagger.assisted.Assisted
import dagger.assisted.AssistedFactory
import dagger.assisted.AssistedInject
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch

/**
 * A post from Room while its current version loads. The post is read from the stored row only,
 * so the saved state holds nothing but the id the screen was opened with. A post that is gone
 * once loading finished (not on the server, or deleted by a refresh of the news tab because it
 * is no longer on its page) is not found.
 */
@HiltViewModel(assistedFactory = PostDetailViewModel.Factory::class)
class PostDetailViewModel @AssistedInject constructor(
    private val repository: NewsRepository,
    @param:Assisted private val postId: Int,
) : ViewModel() {

    private val articleLoad = MutableStateFlow<ArticleLoad>(ArticleLoad.Loading)

    val uiState: StateFlow<PostDetailUiState> = combine(repository.article(postId), articleLoad) { article, load ->
        PostDetailUiState(
            isLoading = load == ArticleLoad.Loading,
            article = article,
            isError = (load as? ArticleLoad.Failed)?.throwable?.takeIf { article?.body == null },
            isNotFound = article == null && load == ArticleLoad.Done,
        )
    }
        .catch { throwable -> emit(PostDetailUiState(isError = throwable)) }
        .stateIn(viewModelScope, SharingStarted.Eagerly, PostDetailUiState(isLoading = true))

    init {
        loadArticle()
    }

    fun acceptIntent(intent: PostDetailIntent) {
        when (intent) {
            PostDetailIntent.Retry -> loadArticle()
        }
    }

    private fun loadArticle() {
        viewModelScope.launch {
            articleLoad.value = ArticleLoad.Loading
            articleLoad.value = resultOf { repository.refreshArticle(postId) }
                .fold(onSuccess = { ArticleLoad.Done }, onFailure = { ArticleLoad.Failed(it) })
        }
    }

    private sealed interface ArticleLoad {
        data object Loading : ArticleLoad
        data object Done : ArticleLoad
        data class Failed(val throwable: Throwable) : ArticleLoad
    }

    @AssistedFactory
    interface Factory {
        fun create(postId: Int): PostDetailViewModel
    }
}
