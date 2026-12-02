package com.lambdadigamma.news.data

import com.lambdadigamma.core.refresh.FakeRefreshMetadataStore
import com.lambdadigamma.core.refresh.RefreshMetadataKey
import com.lambdadigamma.festival.api.FestivalApi
import com.lambdadigamma.news.data.local.NewsDao
import com.lambdadigamma.news.data.local.NewsPostCached
import com.lambdadigamma.news.data.local.NewsPostSummaryCached
import com.lambdadigamma.news.data.local.NewsSectionCached
import com.lambdadigamma.news.data.local.NewsSectionPostCached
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
    fun `refreshing the feed stores the sections, posts and their order`() = runTest {
        val sections = slot<List<NewsSectionCached>>()
        val posts = slot<List<NewsPostSummaryCached>>()
        val entries = slot<List<NewsSectionPostCached>>()
        coEvery { dao.replaceFeed(capture(sections), capture(posts), capture(entries)) } returns Unit
        val repository = NewsRepository(FakeNewsApi().both(), dao, refreshMetadataStore)

        repository.refreshFeed(force = false)

        assertEquals(
            listOf(
                NewsSectionCached("latest", position = 0, layout = "List", title = "Neuigkeiten", linkTitle = null, linkUrl = null),
                NewsSectionCached("instagram", position = 1, layout = "Grid", title = "Instagram", linkTitle = sections.captured[1].linkTitle, linkUrl = sections.captured[1].linkUrl),
            ),
            sections.captured,
        )
        assertTrue(sections.captured[1].linkUrl!!.isNotBlank())
        assertEquals(listOf(78, 79, 80, 81, 82, 83), entries.captured.filter { it.sectionId == "latest" }.sortedBy { it.position }.map { it.postId })
        assertEquals(18, entries.captured.count { it.sectionId == "instagram" })
        assertEquals(24, posts.captured.size)
        val first = posts.captured.first { it.id == 78 }
        assertEquals("Instagram", first.kind)
        assertEquals(1773478965000L, first.publishedAt)
        assertEquals("https://www.instagram.com/p/DV2-6vnkk3A", first.url)
        assertEquals(listOf(RefreshMetadataKey.NEWS), refreshMetadataStore.markedKeys)
    }

    @Test
    fun `only a forced refresh revalidates with the server`() = runTest {
        val cached = FakeNewsApi()
        val revalidating = FakeNewsApi()
        val repository = NewsRepository(FestivalApi(cached, revalidating), dao, refreshMetadataStore)

        repository.refreshFeed(force = false)
        repository.refreshFeed(force = true)

        assertEquals(1, cached.feedRequests)
        assertEquals(1, revalidating.feedRequests)
    }

    @Test
    fun `a failed refresh keeps the stored feed`() = runTest {
        val repository = NewsRepository(FakeNewsApi(failure = IOException("offline")).both(), dao, refreshMetadataStore)

        assertThrows<IOException> { repository.refreshFeed(force = true) }

        coVerify(exactly = 0) { dao.replaceFeed(any(), any(), any()) }
        assertTrue(refreshMetadataStore.markedKeys.isEmpty())
    }

    @Test
    fun `refreshing an article stores it with its body`() = runTest {
        val stored = slot<NewsPostCached>()
        coEvery { dao.upsertPost(capture(stored)) } returns Unit
        val repository = NewsRepository(FakeNewsApi().both(), dao, refreshMetadataStore)

        repository.refreshArticle(78)

        assertEquals(78, stored.captured.id)
        assertTrue(stored.captured.body!!.startsWith("[{\"type\":\"text\""))
    }

    @Test
    fun `an article the server does not know is deleted instead of failing`() = runTest {
        val repository = NewsRepository(FakeNewsApi().both(), dao, refreshMetadataStore)

        repository.refreshArticle(1)

        coVerify { dao.deletePost(1) }
        coVerify(exactly = 0) { dao.upsertPost(any()) }
    }

    @Test
    fun `any other HTTP error keeps the stored article`() = runTest {
        val repository = NewsRepository(FakeNewsApi(articleErrorCode = 500).both(), dao, refreshMetadataStore)

        val error = assertThrows<HttpException> { repository.refreshArticle(1) }

        assertEquals(500, error.code())
        coVerify(exactly = 0) { dao.deletePost(any()) }
    }
}
