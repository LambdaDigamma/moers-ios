@file:OptIn(kotlin.time.ExperimentalTime::class)

package com.lambdadigamma.news.data

import com.lambdadigamma.festival.api.generated.models.NewsItem
import com.lambdadigamma.news.data.local.NewsPostCached
import com.lambdadigamma.news.data.local.NewsPostSummaryCached
import com.lambdadigamma.news.data.local.NewsSectionCached
import com.lambdadigamma.news.data.local.NewsSectionPostCached
import com.lambdadigamma.news.data.local.NewsSectionWithPostsCached
import com.lambdadigamma.news.domain.NewsArticle
import com.lambdadigamma.news.domain.NewsFeed
import com.lambdadigamma.news.domain.NewsKind
import com.lambdadigamma.news.domain.NewsLayout
import com.lambdadigamma.news.domain.NewsLink
import com.lambdadigamma.news.domain.NewsPost
import com.lambdadigamma.news.domain.NewsSection
import com.lambdadigamma.pages.content.CachedJson
import com.lambdadigamma.pages.content.toBody
import com.lambdadigamma.pages.content.toPicture
import com.lambdadigamma.pages.content.toVideoClip
import java.util.Date
import com.lambdadigamma.festival.api.generated.models.NewsArticle as NewsArticleDto
import com.lambdadigamma.festival.api.generated.models.NewsFeed as NewsFeedDto
import com.lambdadigamma.festival.api.generated.models.NewsSection as NewsSectionDto

// API -> domain

fun NewsFeedDto.toDomain() = NewsFeed(sections = sections.map { it.toDomain() })

fun NewsSectionDto.toDomain() = NewsSection(
    id = id,
    layout = when (layout) {
        NewsSectionDto.Layout.hero -> NewsLayout.Hero
        NewsSectionDto.Layout.videos -> NewsLayout.Videos
        NewsSectionDto.Layout.list -> NewsLayout.List
        NewsSectionDto.Layout.grid -> NewsLayout.Grid
    },
    title = title,
    posts = items.map { it.toDomain() },
    link = link?.let { NewsLink(title = it.title, url = it.url) },
)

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

/** The rows that store a feed. */
data class NewsFeedRows(
    val sections: List<NewsSectionCached>,
    val posts: List<NewsPostSummaryCached>,
    val entries: List<NewsSectionPostCached>,
)

fun NewsFeed.toRows() = NewsFeedRows(
    sections = sections.mapIndexed { position, section ->
        NewsSectionCached(
            id = section.id,
            position = position,
            layout = section.layout.name,
            title = section.title,
            linkTitle = section.link?.title,
            linkUrl = section.link?.url,
        )
    },
    posts = sections.flatMap { it.posts }.distinctBy { it.id }.map { it.toSummaryRow() },
    entries = sections.flatMap { section ->
        section.posts.distinctBy { it.id }.mapIndexed { position, post ->
            NewsSectionPostCached(sectionId = section.id, postId = post.id, position = position)
        }
    },
)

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

private fun NewsPost.toSummaryRow() = NewsPostSummaryCached(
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

/**
 * The stored feed. A section whose layout this app version does not know is kept and drawn as
 * a list: the layout only decides how its posts look.
 */
fun List<NewsSectionWithPostsCached>.toDomain() = NewsFeed(
    sections = map { row ->
        val layout = CachedJson.decodeEnum<NewsLayout>(row.section.layout, "news section layout")
            ?: NewsLayout.List
        NewsSection(
            id = row.section.id,
            layout = layout,
            title = row.section.title,
            posts = row.entries.sortedBy { it.entry.position }.mapNotNull { it.post.toDomain() },
            link = row.section.linkTitle?.let { title ->
                row.section.linkUrl?.let { url -> NewsLink(title = title, url = url) }
            },
        )
    },
)

/** The stored article; its body is null when it was not loaded yet or no longer decodes. */
fun NewsPostCached.toDomain(): NewsArticle? {
    val post = NewsPostSummaryCached(id, kind, title, summary, publishedAt, image, video, url).toDomain()
        ?: return null
    return NewsArticle(post = post, body = body?.let { CachedJson.decode(CachedJson.body, it, "news body") })
}

private fun NewsPostSummaryCached.toDomain(): NewsPost? {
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
