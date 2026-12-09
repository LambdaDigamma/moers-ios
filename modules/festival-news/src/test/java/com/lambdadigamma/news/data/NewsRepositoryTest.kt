package com.lambdadigamma.news.data

import com.lambdadigamma.core.refresh.FakeRefreshMetadataStore
import com.lambdadigamma.core.refresh.RefreshMetadataKey
import com.lambdadigamma.festival.api.FestivalApi
import com.lambdadigamma.news.data.local.NewsBlockCached
import com.lambdadigamma.news.data.local.NewsBlockPostCached
import com.lambdadigamma.news.data.local.NewsDao
import com.lambdadigamma.news.data.local.NewsPostCached
import com.lambdadigamma.news.data.local.NewsPostSummaryCached
import com.lambdadigamma.news.domain.PageBlock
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
import kotlin.test.assertIs
import kotlin.test.assertTrue

class NewsRepositoryTest {

    private val dao = mockk<NewsDao>(relaxed = true)
    private val refreshMetadataStore = FakeRefreshMetadataStore()

    private fun repository(api: FakeNewsApi = FakeNewsApi()) =
        NewsRepository(api.both(), api.pages(), dao, refreshMetadataStore)

    @Test
    fun `refreshing the page stores its blocks, their posts and the order of both`() = runTest {
        val blocks = slot<List<NewsBlockCached>>()
        val posts = slot<List<NewsPostSummaryCached>>()
        val entries = slot<List<NewsBlockPostCached>>()
        coEvery { dao.replacePage(capture(blocks), capture(posts), capture(entries)) } returns Unit

        repository().refreshPage(force = false)

        assertEquals(
            listOf(
                "welcome-text" to "Text",
                "anreise-banner" to "Banner",
                "latest" to "Section",
                "instagram" to "Section",
                "text-mxbzl47ledabdqeb" to "Text",
            ),
            blocks.captured.map { it.id to it.type },
        )
        assertEquals(listOf(0, 1, 2, 3, 4), blocks.captured.map { it.position })
        val banner = blocks.captured[1]
        assertEquals("Anreise", banner.title)
        assertEquals(FakeNewsApi.ARRIVAL_PAGE_ID, banner.pageId)
        assertEquals("Anreise", banner.pageTitle)
        val latest = blocks.captured[2]
        assertEquals("Neuigkeiten" to "List", latest.title to latest.layout)
        assertEquals("Willkommen", blocks.captured[0].title)
        assertTrue(blocks.captured[0].text!!.contains("\"doc\""))
        assertEquals(
            listOf(78, 79, 80, 81, 82, 83),
            entries.captured.filter { it.blockId == "latest" }.sortedBy { it.position }.map { it.postId },
        )
        assertEquals(18, entries.captured.count { it.blockId == "instagram" })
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
        val repository = NewsRepository(
            FestivalApi(cached, revalidating),
            FestivalApi(cached, revalidating),
            dao,
            refreshMetadataStore,
        )

        repository.refreshPage(force = false)
        repository.refreshPage(force = true)

        assertEquals(1, cached.screenRequests)
        assertEquals(1, revalidating.screenRequests)
    }

    @Test
    fun `a failed refresh keeps the stored page`() = runTest {
        val repository = repository(FakeNewsApi(failure = IOException("offline")))

        assertThrows<IOException> { repository.refreshPage(force = true) }

        coVerify(exactly = 0) { dao.replacePage(any(), any(), any()) }
        assertTrue(refreshMetadataStore.markedKeys.isEmpty())
    }

    @Test
    fun `while no page is shown on the news tab, the stored page is cleared`() = runTest {
        repository(FakeNewsApi(screenErrorCode = 404)).refreshPage(force = true)

        coVerify { dao.replacePage(emptyList(), emptyList(), emptyList()) }
        assertEquals(listOf(RefreshMetadataKey.NEWS), refreshMetadataStore.markedKeys)
    }

    @Test
    fun `any other HTTP error keeps the stored page`() = runTest {
        val error = assertThrows<HttpException> {
            repository(FakeNewsApi(screenErrorCode = 500)).refreshPage(force = true)
        }

        assertEquals(500, error.code())
        coVerify(exactly = 0) { dao.replacePage(any(), any(), any()) }
    }

    @Test
    fun `loads a page a banner leads to`() = runTest {
        val page = repository().loadPage(FakeNewsApi.ARRIVAL_PAGE_ID, force = false)

        assertEquals("Anreise", page.title)
        val text = assertIs<PageBlock.Text>(page.blocks.single())
        assertEquals("So kommst du hin", text.heading)
    }

    @Test
    fun `a page the server does not know fails to load`() = runTest {
        val error = assertThrows<HttpException> { repository().loadPage("unknown", force = true) }

        assertEquals(404, error.code())
    }

    @Test
    fun `refreshing an article stores it with its body`() = runTest {
        val stored = slot<NewsPostCached>()
        coEvery { dao.upsertPost(capture(stored)) } returns Unit

        repository().refreshArticle(78)

        assertEquals(78, stored.captured.id)
        assertTrue(stored.captured.body!!.startsWith("[{\"type\":\"text\""))
    }

    @Test
    fun `an article the server does not know is deleted instead of failing`() = runTest {
        repository().refreshArticle(1)

        coVerify { dao.deletePost(1) }
        coVerify(exactly = 0) { dao.upsertPost(any()) }
    }

    @Test
    fun `any other HTTP error keeps the stored article`() = runTest {
        val error = assertThrows<HttpException> { repository(FakeNewsApi(articleErrorCode = 500)).refreshArticle(1) }

        assertEquals(500, error.code())
        coVerify(exactly = 0) { dao.deletePost(any()) }
    }
}
