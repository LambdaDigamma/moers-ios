package com.lambdadigamma.news.presentation.list

import androidx.compose.runtime.Immutable
import com.lambdadigamma.news.domain.NewsFeed

@Immutable
data class NewsListUiState(
    val isLoading: Boolean = false,
    val isRefreshing: Boolean = false,
    val feed: NewsFeed = NewsFeed(),
    val isError: Throwable? = null,
)
