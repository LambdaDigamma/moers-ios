package com.lambdadigamma.news.presentation.detail

sealed interface PostDetailIntent {
    /** Loads the post again after it failed to load or was not found. */
    data object Retry : PostDetailIntent
}
