package com.lambdadigamma.news.data

import com.lambdadigamma.festival.api.FestivalJson
import com.lambdadigamma.festival.api.generated.models.FestivalV2NewsShow200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2ScreensNews200Response
import com.lambdadigamma.news.data.local.NewsBlockEntryCached
import com.lambdadigamma.news.data.local.NewsBlockWithPostsCached
import com.lambdadigamma.news.domain.BannerTarget
import com.lambdadigamma.news.domain.NewsKind
import com.lambdadigamma.news.domain.NewsLayout
import com.lambdadigamma.news.domain.PageBlock
import com.lambdadigamma.pages.content.BodyBlock
import org.junit.jupiter.api.Test
import java.util.Date
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull
import com.lambdadigamma.festival.api.PageBlock as PageBlockDto

class NewsMappingTest {

    private val pageDto = FakeNewsApi.fixture<FestivalV2ScreensNews200Response>("news-screen").data
    private val articleDto = FakeNewsApi.fixture<FestivalV2NewsShow200Response>("news-article").data

    /** Banners with each kind of target, and one without. */
    private val bannersDto = FestivalJson.decodeFromString<List<PageBlockDto>>(
        """
        [
          {"type": "banner", "id": "tickets", "image": {"url": "https://moers.app/b.jpg", "width": 1600, "height": 900, "alt": null, "credits": null},
            "title": "Tickets", "url": "https://moers-festival.de/tickets"},
          {"type": "banner", "id": "lineup", "image": {"url": "https://moers.app/c.jpg", "width": null, "height": null, "alt": "Bühne", "credits": null},
            "title": "Line-up", "subtitle": "Alle Konzerte", "post": {"id": 7, "kind": "article", "title": "Line-up", "summary": null,
            "published_at": "2026-05-22T10:00:00Z", "url": "https://moers-festival.de/news/7"}},
          {"type": "banner", "id": "arrival", "image": {"url": "https://moers.app/d.jpg", "width": 1, "height": 1, "alt": null, "credits": null},
            "title": "Anreise", "page": {"id": "01a24c06-f161-701c-be69-4c919f287973", "title": "Anreise"}},
          {"type": "banner", "id": "plain", "image": {"url": "https://moers.app/e.jpg", "width": 1, "height": 1, "alt": null, "credits": null},
            "title": "Moers"}
        ]
        """.trimIndent(),
    )

    @Test
    fun `maps the page to its blocks in order`() {
        val page = pageDto.toDomain()

        assertEquals("News", page.title)
        val welcome = assertIs<PageBlock.Text>(page.blocks[0])
        assertEquals("Willkommen", welcome.heading)
        assertEquals("paragraph", welcome.text.content.first().type)
        val banner = assertIs<PageBlock.Banner>(page.blocks[1])
        assertEquals("Wie du zum Festival kommst", banner.subtitle)
        assertEquals(1600, banner.picture.width)
        assertEquals(BannerTarget.Page(id = FakeNewsApi.ARRIVAL_PAGE_ID, title = "Anreise"), banner.target)
        val latest = assertIs<PageBlock.Section>(page.blocks[2]).section
        assertEquals(NewsLayout.List, latest.layout)
        val post = latest.posts.first()
        assertEquals(78, post.id)
        assertEquals(NewsKind.Instagram, post.kind)
        assertEquals(Date.from(java.time.Instant.parse("2026-03-14T09:02:45Z")), post.publishedAt)
        assertEquals(1080, post.image?.width)
        assertEquals("https://www.instagram.com/p/DV2-6vnkk3A", post.url)
        assertEquals(NewsLayout.Grid, assertIs<PageBlock.Section>(page.blocks[3]).section.layout)
        assertEquals("Hallo Moers", assertIs<PageBlock.Text>(page.blocks[4]).heading)
    }

    @Test
    fun `a banner leads to its url, post or page, or nowhere`() {
        val targets = bannersDto.map { assertIs<PageBlock.Banner>(it.toDomain()).target }

        assertEquals(BannerTarget.Url("https://moers-festival.de/tickets"), targets[0])
        assertEquals(7, assertIs<BannerTarget.Post>(targets[1]).post.id)
        assertEquals(BannerTarget.Page(id = FakeNewsApi.ARRIVAL_PAGE_ID, title = "Anreise"), targets[2])
        assertNull(targets[3])
    }

    @Test
    fun `a section that lists a post twice shows it once`() {
        val section = assertIs<PageBlockDto.Section>(pageDto.blocks[2]).block
        val twice = section.copy(items = section.items + section.items.first())

        assertEquals(listOf(78, 79, 80, 81, 82, 83), twice.toDomain().posts.map { it.id })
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
    fun `a page survives the way through Room rows`() {
        val blocks = pageDto.toDomain().blocks + bannersDto.map { it.toDomain() }

        assertEquals(blocks, blocks.toRows().stored().toDomain())
    }

    @Test
    fun `stored rows that no longer decode are left out`() {
        val rows = pageDto.toDomain().blocks.toRows()
        val latest = rows.stored().single { it.block.id == "latest" }
        val damaged = rows.stored().map { stored ->
            when (stored.block.id) {
                "welcome-text" -> stored.copy(block = stored.block.copy(text = "{\"doc\":1}"))
                "anreise-banner" -> stored.copy(block = stored.block.copy(image = "{\"src\":1}"))
                "instagram" -> stored.copy(block = stored.block.copy(type = "Carousel"))
                "latest" -> stored.copy(
                    entries = stored.entries.map { entry ->
                        when (entry.entry.position) {
                            0 -> entry.copy(post = entry.post.copy(kind = "Podcast"))
                            1 -> entry.copy(post = entry.post.copy(image = "{\"src\":1}"))
                            else -> entry
                        }
                    },
                )
                else -> stored
            }
        }

        val blocks = damaged.toDomain()

        assertEquals(listOf("latest", "text-mxbzl47ledabdqeb"), blocks.map { it.id })
        assertEquals(
            latest.entries.sortedBy { it.entry.position }.drop(2).map { it.entry.postId },
            assertIs<PageBlock.Section>(blocks.first()).section.posts.map { it.id },
        )
    }

    @Test
    fun `a stored section of an unknown layout is drawn as a list`() {
        val stored = pageDto.toDomain().blocks.toRows().stored().single { it.block.id == "instagram" }

        val blocks = listOf(stored.copy(block = stored.block.copy(layout = "Carousel"))).toDomain()

        val section = assertIs<PageBlock.Section>(blocks.single()).section
        assertEquals(NewsLayout.List, section.layout)
        assertEquals(18, section.posts.size)
    }

    @Test
    fun `a banner whose stored post is gone leads nowhere`() {
        val stored = bannersDto.map { it.toDomain() }.toRows().stored().single { it.block.id == "lineup" }

        val banner = assertIs<PageBlock.Banner>(listOf(stored.copy(entries = emptyList())).toDomain().single())

        assertNull(banner.target)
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

    /** The rows as Room reads them back: entries in no particular order. */
    private fun NewsPageRows.stored(): List<NewsBlockWithPostsCached> {
        val postsById = posts.associateBy { it.id }
        return blocks.map { block ->
            NewsBlockWithPostsCached(
                block = block,
                entries = entries
                    .filter { it.blockId == block.id }
                    .reversed()
                    .map { NewsBlockEntryCached(entry = it, post = postsById.getValue(it.postId)) },
            )
        }
    }
}
