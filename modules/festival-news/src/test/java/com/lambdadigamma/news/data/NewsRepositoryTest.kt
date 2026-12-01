package com.lambdadigamma.news.data

import com.lambdadigamma.core.refresh.FakeRefreshMetadataStore
import com.lambdadigamma.core.refresh.RefreshMetadataKey
import com.lambdadigamma.news.data.local.NewsDao
import com.lambdadigamma.news.data.local.NewsPostCached
import io.mockk.coEvery
import io.mockk.coVerify
import io.mockk.mockk
import io.mockk.slot
import kotlinx.coroutines.test.runTest
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.assertThrows
import retrofit2.HttpException
import java.io.IOException
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class NewsRepositoryTest {

    private val dao = mockk<NewsDao>(relaxed = true)
    private val refreshMetadataStore = FakeRefreshMetadataStore()

    @Test
    fun `refreshing the feed stores its rows and the refresh time`() = runTest {
        val repository = NewsRepository(FakeNewsApi(), dao, refreshMetadataStore)

        repository.refreshFeed()

        val expected = FakeNewsApi.fixture<com.lambdadigamma.festival.api.generated.models.FestivalV2NewsFeed200Response>("news-feed")
            .data.toDomain().toRows()
        coVerify { dao.replaceFeed(expected.sections, expected.posts, expected.entries) }
        assertEquals(listOf(RefreshMetadataKey.NEWS), refreshMetadataStore.markedKeys)
    }

    @Test
    fun `a failed refresh keeps the stored feed`() = runTest {
        val repository = NewsRepository(FakeNewsApi(failure = IOException("offline")), dao, refreshMetadataStore)

        assertThrows<IOException> { repository.refreshFeed() }

        coVerify(exactly = 0) { dao.replaceFeed(any(), any(), any()) }
        assertTrue(refreshMetadataStore.markedKeys.isEmpty())
    }

    @Test
    fun `refreshing an article stores it with its body`() = runTest {
        val stored = slot<NewsPostCached>()
        coEvery { dao.upsertPost(capture(stored)) } returns Unit
        val repository = NewsRepository(FakeNewsApi(), dao, refreshMetadataStore)

        repository.refreshArticle(78)

        assertEquals(78, stored.captured.id)
        assertEquals(1, stored.captured.body?.size)
    }

    @Test
    fun `a missing article is an HTTP error`() = runTest {
        val repository = NewsRepository(FakeNewsApi(), dao, refreshMetadataStore)

        assertThrows<HttpException> { repository.refreshArticle(1) }
    }
}
