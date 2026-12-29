package com.lambdadigamma.news.presentation.page

import androidx.compose.runtime.Immutable
import com.lambdadigamma.news.domain.Page

@Immutable
data class PageUiState(
    val isLoading: Boolean = false,
    val isRefreshing: Boolean = false,
    val page: Page? = null,
    /** Why the last load failed; with a [page] shown, it stays on screen. */
    val error: Throwable? = null,
)
