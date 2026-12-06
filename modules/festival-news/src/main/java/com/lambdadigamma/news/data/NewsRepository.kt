package com.lambdadigamma.news.data

import com.lambdadigamma.core.extensions.resultOf
import com.lambdadigamma.core.refresh.RefreshMetadataKey
import com.lambdadigamma.core.refresh.RefreshMetadataStore
import com.lambdadigamma.festival.api.FestivalApi
import com.lambdadigamma.festival.api.generated.apis.NewsApi
import com.lambdadigamma.festival.api.generated.apis.PagesApi
import com.lambdadigamma.festival.api.requireBody
import com.lambdadigamma.news.data.local.NewsDao
import com.lambdadigamma.news.domain.NewsArticle
import com.lambdadigamma.news.domain.Page
import com.lambdadigamma.news.domain.PageBlock
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * The news tab: the blocks of its page, read from Room and refreshed from
 * `v2/festival/screens/news`; posts from `v2/festival/news`; other pages from `v2/festival/pages`.
 */
@Singleton
class NewsRepository @Inject constructor(
    private val newsApi: FestivalApi<NewsApi>,
    private val pagesApi: FestivalApi<PagesApi>,
    private val dao: NewsDao,
    private val refreshMetadataStore: RefreshMetadataStore,
) {

    fun page(): Flow<List<PageBlock>> = dao.getPage().map { it.toDomain() }

    fun article(postId: Int): Flow<NewsArticle?> = dao.getPost(postId).map { it?.toDomain() }

    /**
     * [force] asks the server even when the cached page is still fresh (pull to refresh). While
     * no page is shown on the news tab (404), the tab is empty instead of showing an old page.
     */
    suspend fun refreshPage(force: Boolean) {
        val response = pagesApi.forRefresh(force).festivalV2ScreensNews()
        val blocks = if (response.code() == HTTP_NOT_FOUND) {
            emptyList()
        } else {
            response.requireBody().data.toDomain().blocks
        }
        val rows = blocks.toRows()
        dao.replacePage(blocks = rows.blocks, posts = rows.posts, entries = rows.entries)
        resultOf { refreshMetadataStore.markSuccessfulRefresh(RefreshMetadataKey.NEWS) }
            .onFailure { Timber.w(it, "Failed to store news refresh timestamp.") }
    }

    /** A page a banner leads to; [force] revalidates the cached response (pull to refresh). */
    suspend fun loadPage(pageId: String, force: Boolean): Page =
        pagesApi.forRefresh(force).festivalV2PagesShow(page = pageId).requireBody().data.toDomain()

    /**
     * Stores the current version of a post. A post the server does not know (404) is deleted, so
     * a stale copy stops showing and the post reads as not found.
     */
    suspend fun refreshArticle(postId: Int) {
        val response = newsApi.cached.festivalV2NewsShow(post = postId)
        if (response.code() == HTTP_NOT_FOUND) {
            dao.deletePost(postId)
            return
        }
        dao.upsertPost(response.requireBody().data.toDomain().toRow())
    }

    private companion object {
        const val HTTP_NOT_FOUND = 404
    }
}
