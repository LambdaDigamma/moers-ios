package com.lambdadigamma.festival.api

import kotlinx.serialization.SerializationException
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.assertThrows
import kotlin.test.assertEquals
import kotlin.test.assertIs

class ContentBlockTest {

    private val body = """
        [
          {"type": "text", "text": {"type": "doc", "content": [{"type": "paragraph", "content": [
            {"type": "text", "text": "Hello", "marks": [{"type": "link", "attrs": {"href": "https://moers.app", "target": "_blank"}}]}
          ]}]}},
          {"type": "image", "image": {"url": "https://moers.app/a.jpg", "width": 1200, "height": 800, "alt": "Stage", "credits": "Jane"}, "caption": null},
          {"type": "gallery", "images": [{"url": "https://moers.app/b.jpg", "width": null, "height": null, "alt": null, "credits": null}]},
          {"type": "video", "video": {"url": "https://moers.app/v.m3u8", "poster_url": null, "width": 1920, "height": 1080, "duration": 12.5}, "caption": "Clip"},
          {"type": "quote", "text": "Jazz is freedom.", "source": null, "new_field": true},
          {"type": "link", "title": "Tickets", "url": "https://moers-festival.de/tickets"}
        ]
    """.trimIndent()

    @Test
    fun `decodes every block type into its variant`() {
        val blocks = FestivalJson.decodeFromString<List<ContentBlock>>(body)

        val text = assertIs<ContentBlock.Text>(blocks[0])
        val mark = text.block.text.content!!.single().content!!.single().marks!!.single()
        assertEquals("https://moers.app", mark.href)
        assertEquals("Jane", assertIs<ContentBlock.Image>(blocks[1]).block.image.credits)
        assertEquals(1, assertIs<ContentBlock.Gallery>(blocks[2]).block.images.size)
        assertEquals(12.5, assertIs<ContentBlock.Video>(blocks[3]).block.video.duration)
        assertEquals("Jazz is freedom.", assertIs<ContentBlock.Quote>(blocks[4]).block.text)
        assertEquals("Tickets", assertIs<ContentBlock.Link>(blocks[5]).block.title)
    }

    @Test
    fun `encodes and decodes to the same blocks`() {
        val blocks = FestivalJson.decodeFromString<List<ContentBlock>>(body)
        val encoded = FestivalJson.encodeToString(blocks)
        assertEquals(blocks, FestivalJson.decodeFromString<List<ContentBlock>>(encoded))
    }

    @Test
    fun `fails on an unknown block type`() {
        assertThrows<SerializationException> {
            FestivalJson.decodeFromString<List<ContentBlock>>("""[{"type": "poll", "question": "?"}]""")
        }
    }
}
