package com.lambdadigamma.news.data

import com.lambdadigamma.core.extensions.resultOf
import com.lambdadigamma.core.refresh.RefreshMetadataKey
import com.lambdadigamma.core.refresh.RefreshMetadataStore
import com.lambdadigamma.festival.api.FestivalApi
import com.lambdadigamma.festival.api.generated.apis.NewsApi
import com.lambdadigamma.festival.api.requireBody
import com.lambdadigamma.news.data.local.NewsDao
import com.lambdadigamma.news.domain.NewsArticle
import com.lambdadigamma.news.domain.NewsFeed
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/** The news tab: read from Room, refreshed from `v2/festival/news`. */
@Singleton
class NewsRepository @Inject constructor(
    private val api: FestivalApi<NewsApi>,
    private val dao: NewsDao,
    private val refreshMetadataStore: RefreshMetadataStore,
) {

    fun feed(): Flow<NewsFeed> = dao.getFeed().map { it.toDomain() }

    fun article(postId: Int): Flow<NewsArticle?> = dao.getPost(postId).map { it?.toDomain() }

    /** [force] asks the server even when the cached feed is still fresh (pull to refresh). */
    suspend fun refreshFeed(force: Boolean) {
        val rows = api.forRefresh(force).festivalV2NewsFeed().requireBody().data.toDomain().toRows()
        dao.replaceFeed(sections = rows.sections, posts = rows.posts, entries = rows.entries)
        resultOf { refreshMetadataStore.markSuccessfulRefresh(RefreshMetadataKey.NEWS) }
            .onFailure { Timber.w(it, "Failed to store news refresh timestamp.") }
    }

    suspend fun refreshArticle(postId: Int) {
        val article = api.cached.festivalV2NewsShow(post = postId).requireBody().data.toDomain()
        dao.upsertPost(article.toRow())
    }
}
