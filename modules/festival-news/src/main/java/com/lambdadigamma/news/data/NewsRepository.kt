package com.lambdadigamma.news.data

import com.lambdadigamma.core.refresh.RefreshMetadataKey
import com.lambdadigamma.core.refresh.RefreshMetadataStore
import com.lambdadigamma.festival.api.generated.apis.NewsApi
import com.lambdadigamma.festival.api.requireBody
import com.lambdadigamma.news.data.local.NewsDao
import com.lambdadigamma.news.domain.NewsArticle
import com.lambdadigamma.news.domain.NewsFeed
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/** The news tab: read from Room, refreshed from `v2/festival/news`. */
@Singleton
class NewsRepository @Inject constructor(
    private val api: NewsApi,
    private val dao: NewsDao,
    private val refreshMetadataStore: RefreshMetadataStore,
) {

    fun feed(): Flow<NewsFeed> = dao.getFeed().map { it.toDomain() }

    fun article(postId: Int): Flow<NewsArticle?> = dao.getPost(postId).map { it?.toDomain() }

    suspend fun refreshFeed() {
        val rows = api.festivalV2NewsFeed().requireBody().data.toDomain().toRows()
        dao.replaceFeed(sections = rows.sections, posts = rows.posts, entries = rows.entries)
        markRefreshSucceeded()
    }

    suspend fun refreshArticle(postId: Int) {
        val article = api.festivalV2NewsShow(post = postId).requireBody().data.toDomain()
        dao.upsertPost(article.toRow())
    }

    private suspend fun markRefreshSucceeded() {
        try {
            refreshMetadataStore.markSuccessfulRefresh(RefreshMetadataKey.NEWS)
        } catch (cancellation: CancellationException) {
            throw cancellation
        } catch (throwable: Exception) {
            Timber.w(throwable, "Failed to store news refresh timestamp.")
        }
    }
}
