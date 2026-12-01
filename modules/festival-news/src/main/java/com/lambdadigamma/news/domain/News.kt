package com.lambdadigamma.news.domain

import android.os.Parcelable
import com.lambdadigamma.pages.content.BodyBlock
import com.lambdadigamma.pages.content.Picture
import com.lambdadigamma.pages.content.VideoClip
import kotlinx.parcelize.Parcelize
import java.util.Date

/** The news tab: sections in display order. */
@Parcelize
data class NewsFeed(val sections: List<NewsSection> = emptyList()) : Parcelable {
    val isEmpty: Boolean get() = sections.all { it.posts.isEmpty() }
}

@Parcelize
data class NewsSection(
    val id: String,
    val layout: NewsLayout,
    val title: String?,
    val posts: List<NewsPost>,
    val link: NewsLink?,
) : Parcelable

enum class NewsLayout { Hero, Videos, List, Grid }

@Parcelize
data class NewsLink(val title: String, val url: String) : Parcelable

@Parcelize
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
) : Parcelable

enum class NewsKind { Article, Video, Instagram }

/** A post with its body; the body is null until the post was loaded on its own. */
@Parcelize
data class NewsArticle(val post: NewsPost, val body: List<BodyBlock>?) : Parcelable
