package com.lambdadigamma.news.presentation.page

sealed interface PageIntent {
    /** Loads the page again, revalidating a cached copy with the server (pull to refresh, retry). */
    data object Refresh : PageIntent
}
