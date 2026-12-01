package com.lambdadigamma.news.presentation.detail

sealed class PostDetailIntent {
    /** Shows the stored post and loads its current version. */
    data object GetData : PostDetailIntent()
}
