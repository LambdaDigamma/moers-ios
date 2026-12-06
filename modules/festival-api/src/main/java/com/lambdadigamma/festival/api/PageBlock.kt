package com.lambdadigamma.festival.api

import com.lambdadigamma.festival.api.generated.models.PageBannerBlock
import com.lambdadigamma.festival.api.generated.models.PageSectionBlock
import com.lambdadigamma.festival.api.generated.models.PageTextBlock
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
 * One block of a page (`PageBlock` in the API document), written by hand for the same reason
 * as [ContentBlock]. A new block type only comes with a newer API version, so an unknown `type`
 * fails the decoding instead of being skipped.
 */
@Serializable(with = PageBlockSerializer::class)
sealed interface PageBlock {
    data class Section(val block: PageSectionBlock) : PageBlock
    data class Text(val block: PageTextBlock) : PageBlock
    data class Banner(val block: PageBannerBlock) : PageBlock
}

internal object PageBlockSerializer : KSerializer<PageBlock> {

    override val descriptor: SerialDescriptor =
        buildClassSerialDescriptor("com.lambdadigamma.festival.api.PageBlock")

    override fun deserialize(decoder: Decoder): PageBlock {
        val input = decoder as? JsonDecoder
            ?: throw SerializationException("PageBlock can only be decoded from JSON.")
        val element = input.decodeJsonElement()
        val type = (element as? JsonObject)?.get("type")?.jsonPrimitive?.contentOrNull
        val json = input.json
        return when (type) {
            "section" -> PageBlock.Section(json.decodeFromJsonElement(PageSectionBlock.serializer(), element))
            "text" -> PageBlock.Text(json.decodeFromJsonElement(PageTextBlock.serializer(), element))
            "banner" -> PageBlock.Banner(json.decodeFromJsonElement(PageBannerBlock.serializer(), element))
            else -> throw SerializationException("Unknown page block type: $type")
        }
    }

    override fun serialize(encoder: Encoder, value: PageBlock) {
        val output = encoder as? JsonEncoder
            ?: throw SerializationException("PageBlock can only be encoded as JSON.")
        val json = output.json
        val element = when (value) {
            is PageBlock.Section -> json.encodeToJsonElement(PageSectionBlock.serializer(), value.block)
            is PageBlock.Text -> json.encodeToJsonElement(PageTextBlock.serializer(), value.block)
            is PageBlock.Banner -> json.encodeToJsonElement(PageBannerBlock.serializer(), value.block)
        }
        output.encodeJsonElement(element)
    }
}
