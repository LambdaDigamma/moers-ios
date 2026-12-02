package com.lambdadigamma.moersfestival.database

import com.lambdadigamma.news.data.local.NewsPostCached
import com.lambdadigamma.news.data.local.NewsPostSummaryCached
import com.lambdadigamma.news.data.local.NewsSectionCached
import com.lambdadigamma.news.data.local.NewsSectionPostCached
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
    fun `replacing the feed keeps the stored bodies of posts that stay in it`() = runBlocking {
        storeFeedOfTwoPosts()
        dao.upsertPost(summary(1).withBody("[\"stored body\"]"))

        dao.replaceFeed(
            sections = listOf(section("top")),
            posts = listOf(summary(1, title = "Updated"), summary(2)),
            entries = listOf(entry("top", 1, 0), entry("top", 2, 1)),
        )

        val post = dao.getPost(1).first()
        assertEquals("Updated", post?.title)
        assertEquals("[\"stored body\"]", post?.body)
    }

    @Test
    fun `replacing the feed removes posts that are no longer in it`() = runBlocking {
        storeFeedOfTwoPosts()
        dao.upsertPost(summary(2).withBody("[]"))

        dao.replaceFeed(listOf(section("top")), listOf(summary(1)), listOf(entry("top", 1, 0)))

        assertNull(dao.getPost(2).first())
        assertEquals(listOf(1), dao.getFeed().first().single().entries.map { it.post.id })
    }

    @Test
    fun `the feed is read in the order of its sections and entries`() = runBlocking {
        dao.replaceFeed(
            sections = listOf(section("videos", position = 1), section("top", position = 0)),
            posts = listOf(summary(1), summary(2), summary(3)),
            entries = listOf(entry("top", 3, 0), entry("top", 1, 1), entry("videos", 2, 0), entry("videos", 1, 1)),
        )

        val feed = dao.getFeed().first()

        assertEquals(listOf("top", "videos"), feed.map { it.section.id })
        assertEquals(
            listOf(listOf(3, 1), listOf(2, 1)),
            feed.map { section -> section.entries.sortedBy { it.entry.position }.map { it.post.id } },
        )
    }

    @Test
    fun `sections that are no longer sent are removed with their entries`() = runBlocking {
        dao.replaceFeed(
            sections = listOf(section("top"), section("grid", position = 1)),
            posts = listOf(summary(1)),
            entries = listOf(entry("top", 1, 0), entry("grid", 1, 0)),
        )

        dao.replaceFeed(listOf(section("top")), listOf(summary(1)), listOf(entry("top", 1, 0)))

        val feed = dao.getFeed().first()
        assertEquals(listOf("top"), feed.map { it.section.id })
        assertEquals(1, dao.getPost(1).first()?.id)
    }

    private suspend fun storeFeedOfTwoPosts() = dao.replaceFeed(
        sections = listOf(section("top")),
        posts = listOf(summary(1), summary(2)),
        entries = listOf(entry("top", 1, 0), entry("top", 2, 1)),
    )

    private fun section(id: String, position: Int = 0) = NewsSectionCached(
        id = id,
        position = position,
        layout = "List",
        title = id,
        linkTitle = null,
        linkUrl = null,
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

    private fun entry(sectionId: String, postId: Int, position: Int) =
        NewsSectionPostCached(sectionId = sectionId, postId = postId, position = position)

    private fun NewsPostSummaryCached.withBody(body: String) =
        NewsPostCached(id, kind, title, summary, publishedAt, image, video, url, body)
}
