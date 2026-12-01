@file:OptIn(kotlin.time.ExperimentalTime::class)

package com.lambdadigamma.news.data

import com.lambdadigamma.festival.api.generated.models.NewsFeed as NewsFeedDto
import com.lambdadigamma.festival.api.generated.models.NewsArticle as NewsArticleDto
import com.lambdadigamma.festival.api.generated.models.NewsItem
import com.lambdadigamma.festival.api.generated.models.NewsSection as NewsSectionDto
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
import com.lambdadigamma.pages.content.toBody
import com.lambdadigamma.pages.content.toPicture
import com.lambdadigamma.pages.content.toVideoClip
import java.util.Date

// API -> domain

fun NewsFeedDto.toDomain() = NewsFeed(sections = sections.map { it.toDomain() })

fun NewsSectionDto.toDomain() = NewsSection(
    id = id,
    layout = when (layout) {
        NewsSectionDto.Layout.hero -> NewsLayout.Hero
        NewsSectionDto.Layout.videos -> NewsLayout.Videos
        NewsSectionDto.Layout.grid -> NewsLayout.Grid
        NewsSectionDto.Layout.list, NewsSectionDto.Layout.unknown_default_open_api -> NewsLayout.List
    },
    title = title,
    posts = items.map { it.toDomain() },
    link = link?.let { NewsLink(title = it.title, url = it.url) },
)

fun NewsItem.toDomain() = NewsPost(
    id = id,
    kind = when (kind) {
        NewsItem.Kind.instagram -> NewsKind.Instagram
        NewsItem.Kind.video -> NewsKind.Video
        NewsItem.Kind.article, NewsItem.Kind.unknown_default_open_api -> NewsKind.Article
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

fun NewsArticle.toRow() = NewsPostCached(
    id = post.id,
    kind = post.kind.name,
    title = post.title,
    summary = post.summary,
    publishedAt = post.publishedAt?.time,
    image = post.image,
    video = post.video,
    url = post.url,
    body = body,
)

private fun NewsPost.toSummaryRow() = NewsPostSummaryCached(
    id = id,
    kind = kind.name,
    title = title,
    summary = summary,
    publishedAt = publishedAt?.time,
    image = image,
    video = video,
    url = url,
)

// Room -> domain

fun List<NewsSectionWithPostsCached>.toDomain() = NewsFeed(
    sections = map { row ->
        NewsSection(
            id = row.section.id,
            layout = enumValueOrNull<NewsLayout>(row.section.layout) ?: NewsLayout.List,
            title = row.section.title,
            posts = row.entries.sortedBy { it.entry.position }.map { it.post.toDomain() },
            link = row.section.linkTitle?.let { title ->
                row.section.linkUrl?.let { url -> NewsLink(title = title, url = url) }
            },
        )
    },
)

fun NewsPostCached.toDomain() = NewsArticle(
    post = NewsPostSummaryCached(id, kind, title, summary, publishedAt, image, video, url).toDomain(),
    body = body,
)

private fun NewsPostSummaryCached.toDomain() = NewsPost(
    id = id,
    kind = enumValueOrNull<NewsKind>(kind) ?: NewsKind.Article,
    title = title,
    summary = summary,
    publishedAt = publishedAt?.let(::Date),
    image = image,
    video = video,
    url = url,
)

private inline fun <reified T : Enum<T>> enumValueOrNull(name: String): T? =
    enumValues<T>().firstOrNull { it.name == name }
