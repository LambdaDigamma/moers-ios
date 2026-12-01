package com.lambdadigamma.news.presentation.list

sealed class NewsListIntent {
    data object GetNews : NewsListIntent()

    data object RefreshNews : NewsListIntent()

    data class ShowPost(val id: Int) : NewsListIntent()

    data class OpenExternalPost(val url: String) : NewsListIntent()
}
