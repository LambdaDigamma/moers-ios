package com.lambdadigamma.news.presentation.list

sealed class NewsListIntent {
    /** [force]: the user asked, so a fresh cached page is revalidated with the server. */
    data class RefreshNews(val force: Boolean) : NewsListIntent()

    data class ShowPost(val id: Int) : NewsListIntent()

    data class OpenExternalPost(val url: String) : NewsListIntent()

    /** Opens the page a banner leads to; [title] shows until it has loaded. */
    data class ShowPage(val id: String, val title: String) : NewsListIntent()
}
