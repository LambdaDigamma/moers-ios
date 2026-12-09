package com.lambdadigamma.festival.api

import com.lambdadigamma.festival.api.generated.models.NewsItem
import com.lambdadigamma.festival.api.generated.models.PageSectionBlock
import kotlinx.serialization.SerializationException
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.assertThrows
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull

class PageBlockTest {

    private val blocks = """
        [
          {"type": "section", "id": "latest", "layout": "hero", "items": [
            {"id": 7, "kind": "article", "title": "Line-up", "summary": null, "published_at": null, "url": "https://moers-festival.de/news/7"}
          ]},
          {"type": "text", "id": "intro", "text": {"type": "doc", "content": [{"type": "paragraph", "content": [
            {"type": "text", "text": "Hallo", "marks": [{"type": "bold"}]}
          ]}]}},
          {"type": "banner", "id": "tickets", "image": {"url": "https://moers.app/b.jpg", "width": 1600, "height": 900, "alt": null, "credits": null},
            "title": "Tickets", "url": "https://moers-festival.de/tickets", "new_field": true},
          {"type": "banner", "id": "post", "image": {"url": "https://moers.app/c.jpg", "width": null, "height": null, "alt": null, "credits": null},
            "title": "Line-up", "post": {"id": 7, "kind": "video", "title": "Line-up", "summary": null, "published_at": "2026-05-22T10:00:00Z", "url": "https://moers-festival.de/news/7"}},
          {"type": "banner", "id": "plain", "image": {"url": "https://moers.app/d.jpg", "width": 1, "height": 1, "alt": null, "credits": null},
            "title": "Moers", "subtitle": "Pfingsten"}
        ]
    """.trimIndent()

    @Test
    fun `decodes every block type into its variant`() {
        val decoded = FestivalJson.decodeFromString<List<PageBlock>>(blocks)

        val section = assertIs<PageBlock.Section>(decoded[0]).block
        assertEquals(PageSectionBlock.Layout.hero, section.layout)
        assertNull(section.title)
        assertNull(section.link)
        val text = assertIs<PageBlock.Text>(decoded[1]).block
        assertNull(text.heading)
        assertEquals("bold", text.text.content!!.single().content!!.single().marks!!.single().type)
        assertEquals("https://moers-festival.de/tickets", assertIs<PageBlock.Banner>(decoded[2]).block.url)
        assertEquals(NewsItem.Kind.video, assertIs<PageBlock.Banner>(decoded[3]).block.post?.kind)
        val plain = assertIs<PageBlock.Banner>(decoded[4]).block
        assertEquals("Pfingsten", plain.subtitle)
        assertNull(plain.url ?: plain.post ?: plain.page)
    }

    @Test
    fun `encodes and decodes to the same blocks`() {
        val decoded = FestivalJson.decodeFromString<List<PageBlock>>(blocks)
        val encoded = FestivalJson.encodeToString(decoded)
        assertEquals(decoded, FestivalJson.decodeFromString<List<PageBlock>>(encoded))
    }

    @Test
    fun `fails on an unknown block type`() {
        assertThrows<SerializationException> {
            FestivalJson.decodeFromString<List<PageBlock>>("""[{"type": "poll", "id": "p"}]""")
        }
    }
}
