package com.lambdadigamma.news.presentation.detail

import androidx.lifecycle.SavedStateHandle
import com.lambdadigamma.core.base.BaseViewModel
import com.lambdadigamma.news.data.NewsRepository
import dagger.assisted.Assisted
import dagger.assisted.AssistedFactory
import dagger.assisted.AssistedInject
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.emptyFlow
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.merge
import kotlinx.coroutines.flow.onStart

@HiltViewModel(assistedFactory = PostDetailViewModel.Factory::class)
class PostDetailViewModel @AssistedInject constructor(
    private val repository: NewsRepository,
    savedStateHandle: SavedStateHandle,
    @param:Assisted private val postId: Int,
    initialState: PostDetailUiState,
) : BaseViewModel<PostDetailUiState, PostDetailUiState.PartialState, Nothing, PostDetailIntent>(
    savedStateHandle = savedStateHandle,
    initialState = initialState,
) {

    init {
        acceptIntent(PostDetailIntent.GetData)
    }

    override fun mapIntents(intent: PostDetailIntent): Flow<PostDetailUiState.PartialState> =
        when (intent) {
            PostDetailIntent.GetData -> merge(storedArticle(), refresh())
        }

    override fun reduceUiState(
        previousState: PostDetailUiState,
        partialState: PostDetailUiState.PartialState,
    ): PostDetailUiState = when (partialState) {
        PostDetailUiState.PartialState.Loading -> previousState.copy(isLoading = true, isError = null)
        is PostDetailUiState.PartialState.Fetched -> previousState.copy(
            isLoading = partialState.article?.body == null && previousState.isError == null,
            article = partialState.article,
        )
        is PostDetailUiState.PartialState.Error -> previousState.copy(
            isLoading = false,
            isError = partialState.throwable.takeIf { previousState.article?.body == null },
        )
    }

    private fun storedArticle(): Flow<PostDetailUiState.PartialState> = repository.article(postId)
        .map<_, PostDetailUiState.PartialState> { PostDetailUiState.PartialState.Fetched(it) }
        .onStart { emit(PostDetailUiState.PartialState.Loading) }
        .catch { emit(PostDetailUiState.PartialState.Error(it)) }

    private fun refresh(): Flow<PostDetailUiState.PartialState> = flow {
        try {
            repository.refreshArticle(postId)
        } catch (cancellation: CancellationException) {
            throw cancellation
        } catch (throwable: Exception) {
            emit(PostDetailUiState.PartialState.Error(throwable))
        }
    }

    @AssistedFactory
    interface Factory {
        fun create(postId: Int): PostDetailViewModel
    }
}
