package com.lambdadigamma.news.presentation.detail

import android.os.Parcelable
import androidx.compose.runtime.Immutable
import com.lambdadigamma.news.domain.NewsArticle
import kotlinx.parcelize.Parcelize

@Immutable
@Parcelize
data class PostDetailUiState(
    val isLoading: Boolean = false,
    val article: NewsArticle? = null,
    val isError: Throwable? = null,
) : Parcelable {

    sealed class PartialState {
        data object Loading : PartialState()

        data class Fetched(val article: NewsArticle?) : PartialState()

        data class Error(val throwable: Throwable) : PartialState()
    }
}
