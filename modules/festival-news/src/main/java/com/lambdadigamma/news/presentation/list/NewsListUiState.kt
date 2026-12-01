package com.lambdadigamma.news.presentation.list

import android.os.Parcelable
import androidx.compose.runtime.Immutable
import com.lambdadigamma.news.domain.NewsFeed
import kotlinx.parcelize.Parcelize

@Immutable
@Parcelize
data class NewsListUiState(
    val isLoading: Boolean = false,
    val isRefreshing: Boolean = false,
    val feed: NewsFeed = NewsFeed(),
    val isError: Throwable? = null,
) : Parcelable {

    sealed class PartialState {
        data object Loading : PartialState()

        data class Fetched(val feed: NewsFeed) : PartialState()

        data class Error(val throwable: Throwable) : PartialState()

        data object Refreshing : PartialState()

        data class RefreshFailed(val throwable: Throwable) : PartialState()

        data object RefreshFinished : PartialState()
    }
}
