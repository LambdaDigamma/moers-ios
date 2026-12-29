package com.lambdadigamma.festival.api

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.intOrNull
import kotlinx.serialization.json.jsonPrimitive

/**
 * A ProseMirror node (`RichTextNode` in the API document).
 *
 * Written by hand because `attrs` allows additional properties, which the generator turns into
 * a class that does not compile. Known attributes have accessors; others stay in [attrs].
 */
@Serializable
data class RichTextNode(
    @SerialName("type") val type: String,
    @SerialName("text") val text: String? = null,
    @SerialName("attrs") val attrs: JsonObject? = null,
    @SerialName("content") val content: List<RichTextNode>? = null,
    @SerialName("marks") val marks: List<RichTextMark>? = null,
) {
    /** Heading level, 1 to 6. */
    val level: Int? get() = attrs?.get("level")?.jsonPrimitive?.intOrNull

    /** First number of an ordered list. */
    val start: Int? get() = attrs?.get("start")?.jsonPrimitive?.intOrNull
}

/** A ProseMirror mark (`RichTextMark` in the API document). */
@Serializable
data class RichTextMark(
    @SerialName("type") val type: String,
    @SerialName("attrs") val attrs: JsonObject? = null,
) {
    /** Target of a link mark. */
    val href: String? get() = attrs?.get("href")?.jsonPrimitive?.contentOrNull
}
