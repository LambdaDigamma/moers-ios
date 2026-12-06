package com.lambdadigamma.moersfestival.database

import com.lambdadigamma.news.data.local.NewsBlockCached
import com.lambdadigamma.news.data.local.NewsBlockPostCached
import com.lambdadigamma.news.data.local.NewsPostCached
import com.lambdadigamma.news.data.local.NewsPostSummaryCached
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.junit.jupiter.api.AfterEach
import org.junit.jupiter.api.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

/** NewsDao on an in-memory database (bundled SQLite driver on the JVM). */
class NewsDaoTest {

    private val database = inMemoryAppDatabase()
    private val dao = database.newsDao()

    @AfterEach
    fun tearDown() = database.close()

    @Test
    fun `replacing the page keeps the stored bodies of posts that stay on it`() = runBlocking {
        storePageOfTwoPosts()
        dao.upsertPost(summary(1).withBody("[\"stored body\"]"))

        dao.replacePage(
            blocks = listOf(block("top")),
            posts = listOf(summary(1, title = "Updated"), summary(2)),
            entries = listOf(entry("top", 1, 0), entry("top", 2, 1)),
        )

        val post = dao.getPost(1).first()
        assertEquals("Updated", post?.title)
        assertEquals("[\"stored body\"]", post?.body)
    }

    @Test
    fun `replacing the page removes posts that are no longer on it`() = runBlocking {
        storePageOfTwoPosts()
        dao.upsertPost(summary(2).withBody("[]"))

        dao.replacePage(listOf(block("top")), listOf(summary(1)), listOf(entry("top", 1, 0)))

        assertNull(dao.getPost(2).first())
        assertEquals(listOf(1), dao.getPage().first().single().entries.map { it.post.id })
    }

    @Test
    fun `the page is read in the order of its blocks and entries`() = runBlocking {
        dao.replacePage(
            blocks = listOf(block("videos", position = 1), block("top", position = 0)),
            posts = listOf(summary(1), summary(2), summary(3)),
            entries = listOf(entry("top", 3, 0), entry("top", 1, 1), entry("videos", 2, 0), entry("videos", 1, 1)),
        )

        val page = dao.getPage().first()

        assertEquals(listOf("top", "videos"), page.map { it.block.id })
        assertEquals(
            listOf(listOf(3, 1), listOf(2, 1)),
            page.map { block -> block.entries.sortedBy { it.entry.position }.map { it.post.id } },
        )
    }

    @Test
    fun `blocks that are no longer sent are removed with their entries`() = runBlocking {
        dao.replacePage(
            blocks = listOf(block("top"), block("grid", position = 1)),
            posts = listOf(summary(1)),
            entries = listOf(entry("top", 1, 0), entry("grid", 1, 0)),
        )

        dao.replacePage(listOf(block("top")), listOf(summary(1)), listOf(entry("top", 1, 0)))

        val page = dao.getPage().first()
        assertEquals(listOf("top"), page.map { it.block.id })
        assertEquals(1, dao.getPost(1).first()?.id)
    }

    @Test
    fun `texts and banners are stored between sections, and a banner keeps its post`() = runBlocking {
        val text = NewsBlockCached(id = "welcome", position = 0, type = "Text", title = "Willkommen", text = "{}")
        val banner = NewsBlockCached(id = "lineup", position = 2, type = "Banner", title = "Line-up", image = "{}")
        dao.replacePage(
            blocks = listOf(banner, block("top", position = 1), text),
            posts = listOf(summary(1), summary(2)),
            entries = listOf(entry("top", 1, 0), entry("lineup", 2, 0)),
        )

        val page = dao.getPage().first()

        assertEquals(listOf("welcome", "top", "lineup"), page.map { it.block.id })
        assertEquals(text, page.first().block)
        assertEquals(listOf(2), page.last().entries.map { it.post.id })
        assertEquals(2, dao.getPost(2).first()?.id)
    }

    private suspend fun storePageOfTwoPosts() = dao.replacePage(
        blocks = listOf(block("top")),
        posts = listOf(summary(1), summary(2)),
        entries = listOf(entry("top", 1, 0), entry("top", 2, 1)),
    )

    private fun block(id: String, position: Int = 0) = NewsBlockCached(
        id = id,
        position = position,
        type = "Section",
        title = id,
        layout = "List",
    )

    private fun summary(id: Int, title: String = "Post $id") = NewsPostSummaryCached(
        id = id,
        kind = "Article",
        title = title,
        summary = null,
        publishedAt = 1_000L * id,
        image = null,
        video = null,
        url = "https://www.moers-festival.de/news/$id",
    )

    private fun entry(blockId: String, postId: Int, position: Int) =
        NewsBlockPostCached(blockId = blockId, postId = postId, position = position)

    private fun NewsPostSummaryCached.withBody(body: String) =
        NewsPostCached(id, kind, title, summary, publishedAt, image, video, url, body)
}
