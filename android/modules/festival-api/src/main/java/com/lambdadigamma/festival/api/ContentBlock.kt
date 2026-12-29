package com.lambdadigamma.festival.api

import com.lambdadigamma.festival.api.generated.models.GalleryBlock
import com.lambdadigamma.festival.api.generated.models.ImageBlock
import com.lambdadigamma.festival.api.generated.models.LinkBlock
import com.lambdadigamma.festival.api.generated.models.QuoteBlock
import com.lambdadigamma.festival.api.generated.models.TextBlock
import com.lambdadigamma.festival.api.generated.models.VideoBlock
import kotlinx.serialization.KSerializer
import kotlinx.serialization.Serializable
import kotlinx.serialization.SerializationException
import kotlinx.serialization.descriptors.SerialDescriptor
import kotlinx.serialization.descriptors.buildClassSerialDescriptor
import kotlinx.serialization.encoding.Decoder
import kotlinx.serialization.encoding.Encoder
import kotlinx.serialization.json.JsonDecoder
import kotlinx.serialization.json.JsonEncoder
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonPrimitive

/**
 * One part of a body (`ContentBlock` in the API document).
 *
 * The generator turns the document's `oneOf` with a `type` discriminator into one class with
 * every variant's fields, so this type is written by hand and wraps the generated variants.
 * A pinned API version never sends a block type it does not list, so an unknown `type` fails
 * the decoding instead of being skipped.
 */
@Serializable(with = ContentBlockSerializer::class)
sealed interface ContentBlock {
    data class Text(val block: TextBlock) : ContentBlock
    data class Image(val block: ImageBlock) : ContentBlock
    data class Gallery(val block: GalleryBlock) : ContentBlock
    data class Video(val block: VideoBlock) : ContentBlock
    data class Quote(val block: QuoteBlock) : ContentBlock
    data class Link(val block: LinkBlock) : ContentBlock
}

internal object ContentBlockSerializer : KSerializer<ContentBlock> {

    override val descriptor: SerialDescriptor =
        buildClassSerialDescriptor("com.lambdadigamma.festival.api.ContentBlock")

    override fun deserialize(decoder: Decoder): ContentBlock {
        val input = decoder as? JsonDecoder
            ?: throw SerializationException("ContentBlock can only be decoded from JSON.")
        val element = input.decodeJsonElement()
        val type = (element as? JsonObject)?.get("type")?.jsonPrimitive?.contentOrNull
        val json = input.json
        return when (type) {
            "text" -> ContentBlock.Text(json.decodeFromJsonElement(TextBlock.serializer(), element))
            "image" -> ContentBlock.Image(json.decodeFromJsonElement(ImageBlock.serializer(), element))
            "gallery" -> ContentBlock.Gallery(json.decodeFromJsonElement(GalleryBlock.serializer(), element))
            "video" -> ContentBlock.Video(json.decodeFromJsonElement(VideoBlock.serializer(), element))
            "quote" -> ContentBlock.Quote(json.decodeFromJsonElement(QuoteBlock.serializer(), element))
            "link" -> ContentBlock.Link(json.decodeFromJsonElement(LinkBlock.serializer(), element))
            else -> throw SerializationException("Unknown content block type: $type")
        }
    }

    override fun serialize(encoder: Encoder, value: ContentBlock) {
        val output = encoder as? JsonEncoder
            ?: throw SerializationException("ContentBlock can only be encoded as JSON.")
        val json = output.json
        val element = when (value) {
            is ContentBlock.Text -> json.encodeToJsonElement(TextBlock.serializer(), value.block)
            is ContentBlock.Image -> json.encodeToJsonElement(ImageBlock.serializer(), value.block)
            is ContentBlock.Gallery -> json.encodeToJsonElement(GalleryBlock.serializer(), value.block)
            is ContentBlock.Video -> json.encodeToJsonElement(VideoBlock.serializer(), value.block)
            is ContentBlock.Quote -> json.encodeToJsonElement(QuoteBlock.serializer(), value.block)
            is ContentBlock.Link -> json.encodeToJsonElement(LinkBlock.serializer(), value.block)
        }
        output.encodeJsonElement(element)
    }
}
