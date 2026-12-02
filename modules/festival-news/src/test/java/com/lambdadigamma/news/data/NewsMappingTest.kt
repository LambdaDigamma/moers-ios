package com.lambdadigamma.news.data

import com.lambdadigamma.festival.api.generated.models.FestivalV2NewsFeed200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2NewsShow200Response
import com.lambdadigamma.news.data.local.NewsSectionEntryCached
import com.lambdadigamma.news.data.local.NewsSectionWithPostsCached
import com.lambdadigamma.news.domain.NewsKind
import com.lambdadigamma.news.domain.NewsLayout
import com.lambdadigamma.pages.content.BodyBlock
import org.junit.jupiter.api.Test
import java.util.Date
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull

class NewsMappingTest {

    private val feedDto = FakeNewsApi.fixture<FestivalV2NewsFeed200Response>("news-feed").data
    private val articleDto = FakeNewsApi.fixture<FestivalV2NewsShow200Response>("news-article").data

    @Test
    fun `maps the feed to sections of posts`() {
        val feed = feedDto.toDomain()

        assertEquals(feedDto.sections.map { it.id }, feed.sections.map { it.id })
        val post = feed.sections.first().posts.first()
        assertEquals(78, post.id)
        assertEquals(NewsKind.Instagram, post.kind)
        assertEquals(Date.from(java.time.Instant.parse("2026-03-14T09:02:45Z")), post.publishedAt)
        assertEquals(1080, post.image?.width)
        assertEquals("https://www.instagram.com/p/DV2-6vnkk3A", post.url)
    }

    @Test
    fun `maps an article with its body`() {
        val article = articleDto.toDomain()

        assertEquals(78, article.post.id)
        val text = assertIs<BodyBlock.Text>(article.body!!.single())
        assertEquals("doc", text.document.type)
        assertEquals("paragraph", text.document.content.single().type)
    }

    @Test
    fun `a feed survives the way through Room rows`() {
        val feed = feedDto.toDomain()
        val rows = feed.toRows()
        val postsById = rows.posts.associateBy { it.id }
        val stored = rows.sections.map { section ->
            NewsSectionWithPostsCached(
                section = section,
                entries = rows.entries
                    .filter { it.sectionId == section.id }
                    .reversed()
                    .map { NewsSectionEntryCached(entry = it, post = postsById.getValue(it.postId)) },
            )
        }

        assertEquals(feed, stored.toDomain())
    }

    @Test
    fun `stored rows that no longer decode are left out`() {
        val rows = feedDto.toDomain().toRows()
        val section = rows.sections.first()
        val entries = rows.entries.filter { it.sectionId == section.id }
        val postsById = rows.posts.associateBy { it.id }
        val damaged = entries.mapIndexed { index, entry ->
            val post = postsById.getValue(entry.postId)
            NewsSectionEntryCached(
                entry = entry,
                post = when (index) {
                    0 -> post.copy(kind = "Podcast")
                    1 -> post.copy(image = "{\"src\":1}")
                    else -> post
                },
            )
        }

        val feed = listOf(NewsSectionWithPostsCached(section, damaged)).toDomain()

        assertEquals(listOf(section.id), feed.sections.map { it.id })
        assertEquals(entries.drop(2).map { it.postId }, feed.sections.single().posts.map { it.id })
    }

    @Test
    fun `a stored section of an unknown layout is drawn as a list`() {
        val rows = feedDto.toDomain().toRows()
        val section = rows.sections.first()
        val postsById = rows.posts.associateBy { it.id }
        val entries = rows.entries
            .filter { it.sectionId == section.id }
            .map { NewsSectionEntryCached(entry = it, post = postsById.getValue(it.postId)) }

        val feed = listOf(NewsSectionWithPostsCached(section.copy(layout = "Carousel"), entries)).toDomain()

        assertEquals(NewsLayout.List, feed.sections.single().layout)
        assertEquals(entries.map { it.entry.postId }, feed.sections.single().posts.map { it.id })
    }

    @Test
    fun `an article whose body no longer decodes has no body yet`() {
        val row = articleDto.toDomain().toRow().copy(body = "[{\"type\":\"poll\"}]")

        assertNull(row.toDomain()!!.body)
        assertNull(row.copy(kind = "Podcast").toDomain())
    }

    @Test
    fun `an article survives the way through Room`() {
        val article = articleDto.toDomain()

        assertEquals(article, article.toRow().toDomain())
        assertNull(article.copy(body = null).toRow().body)
    }
}
