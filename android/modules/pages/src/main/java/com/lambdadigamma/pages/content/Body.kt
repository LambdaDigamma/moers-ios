package com.lambdadigamma.pages.content

import android.os.Parcelable
import kotlinx.parcelize.Parcelize
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

/** A picture of an event, venue or post. */
@Parcelize
@Serializable
data class Picture(
    val url: String,
    val width: Int? = null,
    val height: Int? = null,
    val alt: String? = null,
    val credits: String? = null,
) : Parcelable

/** A video file or an HLS playlist the system player can open. */
@Parcelize
@Serializable
data class VideoClip(
    val url: String,
    val posterUrl: String? = null,
    val width: Int? = null,
    val height: Int? = null,
    val durationSeconds: Double? = null,
) : Parcelable

/** A ProseMirror node with the attributes the app renders. */
@Parcelize
@Serializable
data class RichText(
    val type: String,
    val text: String? = null,
    val level: Int? = null,
    val start: Int? = null,
    val marks: List<RichTextMarkup> = emptyList(),
    val content: List<RichText> = emptyList(),
) : Parcelable

@Parcelize
@Serializable
data class RichTextMarkup(
    val type: String,
    val href: String? = null,
) : Parcelable

/** One part of the body of an event or a post. */
@Serializable
sealed interface BodyBlock : Parcelable {

    @Parcelize
    @Serializable
    @SerialName("text")
    data class Text(val document: RichText) : BodyBlock

    @Parcelize
    @Serializable
    @SerialName("image")
    data class Image(val picture: Picture, val caption: String?) : BodyBlock

    @Parcelize
    @Serializable
    @SerialName("gallery")
    data class Gallery(val pictures: List<Picture>) : BodyBlock

    @Parcelize
    @Serializable
    @SerialName("video")
    data class Video(val video: VideoClip, val caption: String?) : BodyBlock

    @Parcelize
    @Serializable
    @SerialName("quote")
    data class Quote(val text: String, val source: String?) : BodyBlock

    @Parcelize
    @Serializable
    @SerialName("link")
    data class Link(val title: String, val url: String) : BodyBlock
}
