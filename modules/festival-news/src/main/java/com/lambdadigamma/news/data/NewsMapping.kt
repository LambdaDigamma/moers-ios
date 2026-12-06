@file:OptIn(kotlin.time.ExperimentalTime::class)

package com.lambdadigamma.news.data

import com.lambdadigamma.festival.api.generated.models.NewsItem
import com.lambdadigamma.news.data.local.NewsPostCached
import com.lambdadigamma.news.data.local.NewsPostSummaryCached
import com.lambdadigamma.news.domain.NewsArticle
import com.lambdadigamma.news.domain.NewsKind
import com.lambdadigamma.news.domain.NewsPost
import com.lambdadigamma.pages.content.CachedJson
import com.lambdadigamma.pages.content.toBody
import com.lambdadigamma.pages.content.toPicture
import com.lambdadigamma.pages.content.toVideoClip
import java.util.Date
import com.lambdadigamma.festival.api.generated.models.NewsArticle as NewsArticleDto

// API -> domain

fun NewsItem.toDomain() = NewsPost(
    id = id,
    kind = when (kind) {
        NewsItem.Kind.article -> NewsKind.Article
        NewsItem.Kind.video -> NewsKind.Video
        NewsItem.Kind.instagram -> NewsKind.Instagram
    },
    title = title,
    summary = summary,
    publishedAt = publishedAt?.let { Date(it.toEpochMilliseconds()) },
    image = image?.toPicture(),
    video = video?.toVideoClip(),
    url = url,
)

fun NewsArticleDto.toDomain() = NewsArticle(post = item.toDomain(), body = blocks.toBody())
// domain -> Room

fun NewsArticle.toRow(): NewsPostCached {
    val summary = post.toSummaryRow()
    return NewsPostCached(
        id = summary.id,
        kind = summary.kind,
        title = summary.title,
        summary = summary.summary,
        publishedAt = summary.publishedAt,
        image = summary.image,
        video = summary.video,
        url = summary.url,
        body = body?.let { CachedJson.encode(CachedJson.body, it) },
    )
}

internal fun NewsPost.toSummaryRow() = NewsPostSummaryCached(
    id = id,
    kind = kind.name,
    title = title,
    summary = summary,
    publishedAt = publishedAt?.time,
    image = image?.let { CachedJson.encode(CachedJson.picture, it) },
    video = video?.let { CachedJson.encode(CachedJson.video, it) },
    url = url,
)

// Room -> domain: rows that no longer decode are left out (a cache miss, see CachedJson)

/** The stored article; its body is null when it was not loaded yet or no longer decodes. */
fun NewsPostCached.toDomain(): NewsArticle? {
    val post = NewsPostSummaryCached(id, kind, title, summary, publishedAt, image, video, url).toDomain()
        ?: return null
    return NewsArticle(post = post, body = body?.let { CachedJson.decode(CachedJson.body, it, "news body") })
}

internal fun NewsPostSummaryCached.toDomain(): NewsPost? {
    val kind = CachedJson.decodeEnum<NewsKind>(kind, "news kind") ?: return null
    val image = image?.let { CachedJson.decode(CachedJson.picture, it, "news image") ?: return null }
    val video = video?.let { CachedJson.decode(CachedJson.video, it, "news video") ?: return null }
    return NewsPost(
        id = id,
        kind = kind,
        title = title,
        summary = summary,
        publishedAt = publishedAt?.let(::Date),
        image = image,
        video = video,
        url = url,
    )
}
