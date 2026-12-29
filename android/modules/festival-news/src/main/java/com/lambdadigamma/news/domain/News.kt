package com.lambdadigamma.news.domain

import com.lambdadigamma.pages.content.BodyBlock
import com.lambdadigamma.pages.content.Picture
import com.lambdadigamma.pages.content.RichText
import com.lambdadigamma.pages.content.VideoClip
import java.util.Date

/** A screen the editors build from blocks: the news tab, or a page a banner leads to. */
data class Page(
    val id: String,
    val title: String,
    val blocks: List<PageBlock>,
)

/** One block of a [Page], drawn in order. */
sealed interface PageBlock {
    /** Stays the same while the block exists. */
    val id: String

    /** Whether the block has anything to draw; a section without posts has not. */
    val hasContent: Boolean

    data class Section(val section: NewsSection) : PageBlock {
        override val id: String get() = section.id
        override val hasContent: Boolean get() = section.posts.isNotEmpty()
    }

    /** Rich text with an optional heading. */
    data class Text(
        override val id: String,
        val heading: String?,
        val text: RichText,
    ) : PageBlock {
        override val hasContent: Boolean get() = true
    }

    /** A large picture with a title; tappable only with a [target]. */
    data class Banner(
        override val id: String,
        val picture: Picture,
        val title: String,
        val subtitle: String?,
        val target: BannerTarget?,
    ) : PageBlock {
        override val hasContent: Boolean get() = true
    }
}

/** Where a banner leads. */
sealed interface BannerTarget {
    /** An address on the web. */
    data class Url(val url: String) : BannerTarget

    /** A post, opened as from a section. */
    data class Post(val post: NewsPost) : BannerTarget

    /** Another page, loaded on its own. */
    data class Page(val id: String, val title: String) : BannerTarget
}

/** Whether any of the blocks has something to draw. */
val List<PageBlock>.hasContent: Boolean get() = any { it.hasContent }

data class NewsSection(
    val id: String,
    val layout: NewsLayout,
    val title: String?,
    val posts: List<NewsPost>,
    val link: NewsLink?,
)

enum class NewsLayout { Hero, Videos, List, Grid }

data class NewsLink(val title: String, val url: String)

data class NewsPost(
    val id: Int,
    val kind: NewsKind,
    val title: String,
    val summary: String?,
    val publishedAt: Date?,
    val image: Picture?,
    val video: VideoClip?,
    /** The Instagram post or the page on the festival website. */
    val url: String,
)

enum class NewsKind { Article, Video, Instagram }

/** A post with its body; the body is null until the post was loaded on its own. */
data class NewsArticle(val post: NewsPost, val body: List<BodyBlock>?)
