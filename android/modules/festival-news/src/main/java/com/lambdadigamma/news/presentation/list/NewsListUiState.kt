package com.lambdadigamma.news.presentation.list

import androidx.compose.runtime.Immutable
import com.lambdadigamma.news.domain.PageBlock

@Immutable
data class NewsListUiState(
    val isLoading: Boolean = false,
    val isRefreshing: Boolean = false,
    /** The blocks of the news tab's page, in order. */
    val blocks: List<PageBlock> = emptyList(),
    val isError: Throwable? = null,
)
