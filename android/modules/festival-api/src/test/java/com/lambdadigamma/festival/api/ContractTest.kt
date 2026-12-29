package com.lambdadigamma.festival.api

import com.lambdadigamma.festival.api.generated.models.Event
import kotlinx.serialization.SerializationException
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.assertThrows
import java.io.File
import kotlin.reflect.KClass
import kotlin.test.assertEquals

/** Ties the hand-written ContentBlock to the discriminator mapping of api/openapi-festival.yml. */
class ContractTest {

    private val samples: Map<String, Pair<String, KClass<out ContentBlock>>> = mapOf(
        "text" to ("""{"type":"text","text":{"type":"doc"}}""" to ContentBlock.Text::class),
        "image" to ("""{"type":"image","image":$IMAGE,"caption":null}""" to ContentBlock.Image::class),
        "gallery" to ("""{"type":"gallery","images":[$IMAGE]}""" to ContentBlock.Gallery::class),
        "video" to (
            """{"type":"video","video":{"url":"https://moers.app/v.m3u8","poster_url":null,"width":null,"height":null,"duration":null},"caption":null}""" to
                ContentBlock.Video::class
            ),
        "quote" to ("""{"type":"quote","text":"Jazz","source":null}""" to ContentBlock.Quote::class),
        "link" to ("""{"type":"link","title":"Tickets","url":"https://moers-festival.de"}""" to ContentBlock.Link::class),
    )

    @Test
    fun `ContentBlock decodes exactly the block types the document maps`() {
        assertEquals(contentBlockDiscriminatorMapping().keys, samples.keys)

        for ((type, sample) in samples) {
            val (json, variant) = sample
            assertEquals(variant, FestivalJson.decodeFromString<ContentBlock>(json)::class, type)
        }
    }

    @Test
    fun `an enum value the document does not list fails like an unknown block`() {
        val event = """{"id":1,"title":"x","start_date":null,"end_date":null,"schedule_display":"someday",
            "open_end":false,"artists":[],"venue_id":null,"url":null,"body":[]}"""

        assertThrows<SerializationException> { FestivalJson.decodeFromString<Event>(event) }
    }

    companion object {
        private const val IMAGE = """{"url":"https://moers.app/a.jpg","width":null,"height":null,"alt":null,"credits":null}"""

        /** `type` -> schema name, read from the ContentBlock discriminator in the API document. */
        fun contentBlockDiscriminatorMapping(): Map<String, String> {
            val lines = File("../../../api/openapi-festival.yml").readLines()
            val start = lines.indexOfFirst { it == "    ContentBlock:" }
            val mapping = lines.drop(start).dropWhile { it.trim() != "mapping:" }.drop(1)
            return mapping
                .takeWhile { it.startsWith("          ") }
                .associate { line ->
                    val (type, reference) = line.trim().split(":", limit = 2)
                    type.trim() to reference.trim().trim('\'').substringAfterLast('/')
                }
        }
    }
}
