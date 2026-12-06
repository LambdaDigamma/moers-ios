package com.lambdadigamma.news.data

import com.lambdadigamma.festival.api.generated.models.PageBannerBlock
import com.lambdadigamma.festival.api.generated.models.PageSectionBlock
import com.lambdadigamma.news.data.local.NewsBlockCached
import com.lambdadigamma.news.data.local.NewsBlockPostCached
import com.lambdadigamma.news.data.local.NewsBlockType
import com.lambdadigamma.news.data.local.NewsBlockWithPostsCached
import com.lambdadigamma.news.data.local.NewsPostSummaryCached
import com.lambdadigamma.news.domain.BannerTarget
import com.lambdadigamma.news.domain.NewsLayout
import com.lambdadigamma.news.domain.NewsLink
import com.lambdadigamma.news.domain.NewsPost
import com.lambdadigamma.news.domain.NewsSection
import com.lambdadigamma.news.domain.Page
import com.lambdadigamma.news.domain.PageBlock
import com.lambdadigamma.pages.content.CachedJson
import com.lambdadigamma.pages.content.toPicture
import com.lambdadigamma.pages.content.toRichText
import com.lambdadigamma.festival.api.PageBlock as PageBlockDto
import com.lambdadigamma.festival.api.generated.models.Page as PageDto

// API -> domain

fun PageDto.toDomain() = Page(id = id, title = title, blocks = blocks.map { it.toDomain() })

fun PageBlockDto.toDomain(): PageBlock = when (this) {
    is PageBlockDto.Section -> PageBlock.Section(block.toDomain())
    is PageBlockDto.Text -> PageBlock.Text(id = block.id, heading = block.heading, text = block.text.toRichText())
    is PageBlockDto.Banner -> PageBlock.Banner(
        id = block.id,
        picture = block.image.toPicture(),
        title = block.title,
        subtitle = block.subtitle,
        target = block.target(),
    )
}

/** A post listed twice is shown once: its id keys it on screen. */
fun PageSectionBlock.toDomain() = NewsSection(
    id = id,
    layout = when (layout) {
        PageSectionBlock.Layout.hero -> NewsLayout.Hero
        PageSectionBlock.Layout.videos -> NewsLayout.Videos
        PageSectionBlock.Layout.list -> NewsLayout.List
        PageSectionBlock.Layout.grid -> NewsLayout.Grid
    },
    title = title,
    posts = items.distinctBy { it.id }.map { it.toDomain() },
    link = link?.let { NewsLink(title = it.title, url = it.url) },
)

/** The API sends at most one target. */
private fun PageBannerBlock.target(): BannerTarget? =
    url?.let { BannerTarget.Url(it) }
        ?: post?.let { BannerTarget.Post(it.toDomain()) }
        ?: page?.let { BannerTarget.Page(id = it.id, title = it.title) }

// domain -> Room

/** The rows that store the blocks of a page. */
data class NewsPageRows(
    val blocks: List<NewsBlockCached>,
    val posts: List<NewsPostSummaryCached>,
    val entries: List<NewsBlockPostCached>,
)

fun List<PageBlock>.toRows() = NewsPageRows(
    blocks = mapIndexed { position, block -> block.toRow(position) },
    posts = flatMap { it.posts() }.distinctBy { it.id }.map { it.toSummaryRow() },
    entries = flatMap { block ->
        block.posts().distinctBy { it.id }.mapIndexed { position, post ->
            NewsBlockPostCached(blockId = block.id, postId = post.id, position = position)
        }
    },
)

/** The posts a block shows or leads to, stored as its entries. */
private fun PageBlock.posts(): List<NewsPost> = when (this) {
    is PageBlock.Section -> section.posts
    is PageBlock.Text -> emptyList()
    is PageBlock.Banner -> listOfNotNull((target as? BannerTarget.Post)?.post)
}

private fun PageBlock.toRow(position: Int): NewsBlockCached = when (this) {
    is PageBlock.Section -> NewsBlockCached(
        id = id,
        position = position,
        type = NewsBlockType.Section.name,
        title = section.title,
        layout = section.layout.name,
        linkTitle = section.link?.title,
        linkUrl = section.link?.url,
    )
    is PageBlock.Text -> NewsBlockCached(
        id = id,
        position = position,
        type = NewsBlockType.Text.name,
        title = heading,
        text = CachedJson.encode(CachedJson.richText, text),
    )
    is PageBlock.Banner -> NewsBlockCached(
        id = id,
        position = position,
        type = NewsBlockType.Banner.name,
        title = title,
        image = CachedJson.encode(CachedJson.picture, picture),
        subtitle = subtitle,
        url = (target as? BannerTarget.Url)?.url,
        pageId = (target as? BannerTarget.Page)?.id,
        pageTitle = (target as? BannerTarget.Page)?.title,
    )
}

// Room -> domain: rows that no longer decode are left out (a cache miss, see CachedJson)

/** The stored blocks of a page, in order. */
fun List<NewsBlockWithPostsCached>.toDomain(): List<PageBlock> = mapNotNull { it.toDomain() }

/**
 * A stored block, or null when it no longer decodes. A section whose layout this app version
 * does not know is kept and drawn as a list: the layout only decides how its posts look.
 */
private fun NewsBlockWithPostsCached.toDomain(): PageBlock? {
    val posts = entries.sortedBy { it.entry.position }.mapNotNull { it.post.toDomain() }
    return when (CachedJson.decodeEnum<NewsBlockType>(block.type, "news block type")) {
        NewsBlockType.Section -> PageBlock.Section(
            NewsSection(
                id = block.id,
                layout = block.layout?.let { CachedJson.decodeEnum<NewsLayout>(it, "news section layout") }
                    ?: NewsLayout.List,
                title = block.title,
                posts = posts,
                link = block.linkTitle?.let { title ->
                    block.linkUrl?.let { url -> NewsLink(title = title, url = url) }
                },
            ),
        )
        NewsBlockType.Text -> block.text
            ?.let { CachedJson.decode(CachedJson.richText, it, "news text") }
            ?.let { text -> PageBlock.Text(id = block.id, heading = block.title, text = text) }
        NewsBlockType.Banner -> {
            val picture = block.image?.let { CachedJson.decode(CachedJson.picture, it, "news banner image") }
            val title = block.title
            if (picture == null || title == null) {
                null
            } else {
                PageBlock.Banner(
                    id = block.id,
                    picture = picture,
                    title = title,
                    subtitle = block.subtitle,
                    target = block.bannerTarget(posts.firstOrNull()),
                )
            }
        }
        null -> null
    }
}

private fun NewsBlockCached.bannerTarget(post: NewsPost?): BannerTarget? =
    url?.let { BannerTarget.Url(it) }
        ?: post?.let { BannerTarget.Post(it) }
        ?: pageId?.let { id -> pageTitle?.let { title -> BannerTarget.Page(id = id, title = title) } }
