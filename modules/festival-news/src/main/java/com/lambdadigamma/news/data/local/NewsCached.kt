package com.lambdadigamma.news.data.local

import androidx.room.Embedded
import androidx.room.Entity
import androidx.room.ForeignKey
import androidx.room.Index
import androidx.room.PrimaryKey
import androidx.room.Relation

/**
 * A news post. `kind` holds an enum name and `image`, `video` and `body` hold JSON of the app's
 * own types: a cache format, see [com.lambdadigamma.pages.content.CachedJson].
 */
@Entity(tableName = "news_posts")
data class NewsPostCached(
    @PrimaryKey val id: Int,
    val kind: String,
    val title: String,
    val summary: String?,
    val publishedAt: Long?,
    val image: String?,
    val video: String?,
    val url: String,
    val body: String?,
)

/** A row of [NewsPostCached] without its body, as a page delivers it. */
data class NewsPostSummaryCached(
    val id: Int,
    val kind: String,
    val title: String,
    val summary: String?,
    val publishedAt: Long?,
    val image: String?,
    val video: String?,
    val url: String,
)

/** The kinds of [NewsBlockCached]; their names are stored. */
enum class NewsBlockType { Section, Text, Banner }

/**
 * A block of the news tab's page, in [position] order. Columns that a [type] does not use are
 * null; `text` (a rich text) and `image` (a picture) hold JSON of the app's own types. The posts
 * of a section, and the post a banner leads to, are [NewsBlockPostCached] entries.
 */
@Entity(tableName = "news_blocks")
data class NewsBlockCached(
    @PrimaryKey val id: String,
    val position: Int,
    val type: String,
    /** The title of a section or a banner, the heading of a text. */
    val title: String?,
    val layout: String? = null,
    val linkTitle: String? = null,
    val linkUrl: String? = null,
    val text: String? = null,
    val image: String? = null,
    val subtitle: String? = null,
    /** The address a banner leads to. */
    val url: String? = null,
    /** The page a banner leads to. */
    val pageId: String? = null,
    val pageTitle: String? = null,
)

@Entity(
    tableName = "news_block_posts",
    primaryKeys = ["blockId", "postId"],
    foreignKeys = [
        ForeignKey(
            entity = NewsBlockCached::class,
            parentColumns = ["id"],
            childColumns = ["blockId"],
            onDelete = ForeignKey.CASCADE,
        ),
        ForeignKey(
            entity = NewsPostCached::class,
            parentColumns = ["id"],
            childColumns = ["postId"],
            onDelete = ForeignKey.CASCADE,
        ),
    ],
    indices = [Index("postId")],
)
data class NewsBlockPostCached(
    val blockId: String,
    val postId: Int,
    val position: Int,
)

data class NewsBlockEntryCached(
    @Embedded val entry: NewsBlockPostCached,
    @Relation(parentColumn = "postId", entityColumn = "id", entity = NewsPostCached::class)
    val post: NewsPostSummaryCached,
)

data class NewsBlockWithPostsCached(
    @Embedded val block: NewsBlockCached,
    @Relation(parentColumn = "id", entityColumn = "blockId", entity = NewsBlockPostCached::class)
    val entries: List<NewsBlockEntryCached>,
)
