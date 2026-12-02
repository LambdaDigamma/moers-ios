package com.lambdadigamma.news.presentation.detail

import androidx.compose.runtime.Immutable
import com.lambdadigamma.news.domain.NewsArticle

@Immutable
data class PostDetailUiState(
    val isLoading: Boolean = false,
    val article: NewsArticle? = null,
    val isError: Throwable? = null,
    val isNotFound: Boolean = false,
)
