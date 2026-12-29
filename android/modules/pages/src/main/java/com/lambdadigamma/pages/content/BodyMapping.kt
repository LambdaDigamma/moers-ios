package com.lambdadigamma.pages.content

import com.lambdadigamma.festival.api.ContentBlock
import com.lambdadigamma.festival.api.RichTextNode
import com.lambdadigamma.festival.api.generated.models.Image
import com.lambdadigamma.festival.api.generated.models.Video

/** Maps the API's content blocks, pictures and videos to the app's types. */
fun ContentBlock.toBodyBlock(): BodyBlock = when (this) {
    is ContentBlock.Text -> BodyBlock.Text(block.text.toRichText())
    is ContentBlock.Image -> BodyBlock.Image(block.image.toPicture(), block.caption)
    is ContentBlock.Gallery -> BodyBlock.Gallery(block.images.map { it.toPicture() })
    is ContentBlock.Video -> BodyBlock.Video(block.video.toVideoClip(), block.caption)
    is ContentBlock.Quote -> BodyBlock.Quote(block.text, block.source)
    is ContentBlock.Link -> BodyBlock.Link(block.title, block.url)
}

fun List<ContentBlock>.toBody(): List<BodyBlock> = map { it.toBodyBlock() }

fun Image.toPicture() = Picture(
    url = url,
    width = width,
    height = height,
    alt = alt,
    credits = credits,
)

fun Video.toVideoClip() = VideoClip(
    url = url,
    posterUrl = posterUrl,
    width = width,
    height = height,
    durationSeconds = duration,
)

fun RichTextNode.toRichText(): RichText = RichText(
    type = type,
    text = text,
    level = level,
    start = start,
    marks = marks.orEmpty().map { RichTextMarkup(type = it.type, href = it.href) },
    content = content.orEmpty().map { it.toRichText() },
)
