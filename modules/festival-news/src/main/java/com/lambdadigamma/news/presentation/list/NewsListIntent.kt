package com.lambdadigamma.news.presentation.list

sealed class NewsListIntent {
    data object GetNews : NewsListIntent()

    /** [force]: the user asked, so a fresh cached feed is revalidated with the server. */
    data class RefreshNews(val force: Boolean) : NewsListIntent()

    data class ShowPost(val id: Int) : NewsListIntent()

    data class OpenExternalPost(val url: String) : NewsListIntent()
}
