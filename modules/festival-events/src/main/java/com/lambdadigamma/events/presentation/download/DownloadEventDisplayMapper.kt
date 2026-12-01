package com.lambdadigamma.events.presentation.download

import com.lambdadigamma.events.domain.EventDetail
import com.lambdadigamma.pages.content.BodyBlock

internal fun EventDetail.toDownloadDisplayable(
    mediaDownloadedEventIds: Set<Int> = emptySet(),
): EventDownloadDisplayable {
    val hasMediaAvailable = downloadMediaUrls().isNotEmpty()

    return EventDownloadDisplayable(
        id = event.id,
        name = event.title,
        hasPageDownloaded = body.isNotEmpty(),
        hasMediaAvailable = hasMediaAvailable,
        hasMediaDownloaded = hasMediaAvailable && event.id in mediaDownloadedEventIds,
    )
}

/** The pictures of an event and its body, for keeping them offline. */
internal fun EventDetail.downloadMediaUrls(): List<String> = buildList {
    event.image?.let { add(it.url) }
    body.forEach { block ->
        when (block) {
            is BodyBlock.Image -> add(block.picture.url)
            is BodyBlock.Gallery -> addAll(block.pictures.map { it.url })
            is BodyBlock.Video -> block.video.posterUrl?.let(::add)
            is BodyBlock.Text, is BodyBlock.Quote, is BodyBlock.Link -> Unit
        }
    }
}.distinct()
