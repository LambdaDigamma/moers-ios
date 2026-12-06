package com.lambdadigamma.pages.content

import com.lambdadigamma.festival.api.ContentBlock
import com.lambdadigamma.festival.api.FestivalJson
import com.lambdadigamma.prosemirror.nodes.MarkType
import com.lambdadigamma.prosemirror.nodes.NodeHardBreak
import com.lambdadigamma.prosemirror.nodes.NodeHeadline
import com.lambdadigamma.prosemirror.nodes.NodeOrderedList
import com.lambdadigamma.prosemirror.nodes.NodeParagraph
import com.lambdadigamma.prosemirror.nodes.NodeText
import org.junit.jupiter.api.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull

class BodyTest {

    private val blocks = FestivalJson.decodeFromString<List<ContentBlock>>(
        """
        [
          {"type": "text", "text": {"type": "doc", "content": [
            {"type": "heading", "attrs": {"level": 2}, "content": [{"type": "text", "text": "Line-up"}]},
            {"type": "paragraph", "content": [
              {"type": "text", "text": "Tickets", "marks": [{"type": "bold"}, {"type": "link", "attrs": {"href": "https://moers-festival.de"}}, {"type": "sparkle"}]},
              {"type": "hardBreak"},
              {"type": "mention", "text": "@moersfestival"}
            ]}
          ]}},
          {"type": "image", "image": {"url": "https://moers.app/a.jpg", "width": 1200, "height": 800, "alt": "Stage", "credits": "Jane"}, "caption": null},
          {"type": "gallery", "images": [{"url": "https://moers.app/b.jpg", "width": null, "height": null, "alt": null, "credits": null}]},
          {"type": "video", "video": {"url": "https://moers.app/v.m3u8", "poster_url": "https://moers.app/p.jpg", "width": 1920, "height": 1080, "duration": 12.5}, "caption": "Clip"},
          {"type": "quote", "text": "Jazz is freedom.", "source": "Someone"},
          {"type": "link", "title": "Tickets", "url": "https://moers-festival.de/tickets"}
        ]
        """.trimIndent(),
    )

    @Test
    fun `maps every block type`() {
        val body = blocks.toBody()

        assertIs<BodyBlock.Text>(body[0])
        assertEquals(BodyBlock.Image(Picture("https://moers.app/a.jpg", 1200, 800, "Stage", "Jane"), caption = null), body[1])
        assertEquals(BodyBlock.Gallery(listOf(Picture("https://moers.app/b.jpg"))), body[2])
        assertEquals(
            BodyBlock.Video(VideoClip("https://moers.app/v.m3u8", "https://moers.app/p.jpg", 1920, 1080, 12.5), caption = "Clip"),
            body[3],
        )
        assertEquals(BodyBlock.Quote("Jazz is freedom.", "Someone"), body[4])
        assertEquals(BodyBlock.Link("Tickets", "https://moers-festival.de/tickets"), body[5])
    }

    @Test
    fun `a body survives the Room column`() {
        val body = blocks.toBody()

        assertEquals(body, CachedJson.decode(CachedJson.body, CachedJson.encode(CachedJson.body, body), "body"))
    }

    @Test
    fun `a stored value that no longer decodes is a cache miss`() {
        assertNull(CachedJson.decode(CachedJson.body, """[{"type":"poll"}]""", "body"))
        assertNull(CachedJson.decode(CachedJson.picture, "not json", "image"))
        assertNull(CachedJson.decodeEnum<RoundTrip>("Gone", "kind"))
        assertEquals(RoundTrip.Kept, CachedJson.decodeEnum<RoundTrip>("Kept", "kind"))
    }

    private enum class RoundTrip { Kept }

    @Test
    fun `an ordered list keeps the number of its first item`() {
        val document = FestivalJson.decodeFromString<ContentBlock>(
            """
            {"type": "text", "text": {"type": "doc", "content": [
              {"type": "orderedList", "attrs": {"start": 3}, "content": [
                {"type": "listItem", "content": [{"type": "paragraph", "content": [{"type": "text", "text": "Third"}]}]},
                {"type": "listItem", "content": [{"type": "paragraph", "content": [{"type": "text", "text": "Fourth"}]}]}
              ]},
              {"type": "orderedList", "content": []}
            ]}}
            """.trimIndent(),
        ).toBodyBlock()

        val lists = assertIs<BodyBlock.Text>(document).document.toDocument().content
        val numbered = assertIs<NodeOrderedList>(lists[0])
        assertEquals(listOf(3, 4), numbered.content!!.indices.map(numbered::numberAt))
        assertEquals(1, assertIs<NodeOrderedList>(lists[1]).numberAt(0))
    }

    @Test
    fun `rich text becomes the renderer's document with headings, known marks and the text of unknown nodes`() {
        val text = assertIs<BodyBlock.Text>(blocks.toBody().first())
        val document = text.document.toDocument()

        val heading = assertIs<NodeHeadline>(document.content[0])
        assertEquals(2, heading.attributes?.level)
        val paragraph = assertIs<NodeParagraph>(document.content[1])
        val link = assertIs<NodeText>(paragraph.content!![0])
        assertEquals("Tickets", link.text)
        assertEquals(MarkType.Bold, link.marks[0])
        assertEquals("https://moers-festival.de", assertIs<MarkType.Link>(link.marks[1]).attrs?.href)
        assertEquals(2, link.marks.size)
        assertIs<NodeHardBreak>(paragraph.content!![1])
        assertEquals("@moersfestival", assertIs<NodeText>(paragraph.content!![2]).text)
    }
}
