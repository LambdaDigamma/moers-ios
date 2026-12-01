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

/** A row of [NewsPostCached] without its body, as the feed delivers it. */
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

@Entity(tableName = "news_sections")
data class NewsSectionCached(
    @PrimaryKey val id: String,
    val position: Int,
    val layout: String,
    val title: String?,
    val linkTitle: String?,
    val linkUrl: String?,
)

@Entity(
    tableName = "news_section_posts",
    primaryKeys = ["sectionId", "postId"],
    foreignKeys = [
        ForeignKey(
            entity = NewsSectionCached::class,
            parentColumns = ["id"],
            childColumns = ["sectionId"],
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
data class NewsSectionPostCached(
    val sectionId: String,
    val postId: Int,
    val position: Int,
)

data class NewsSectionEntryCached(
    @Embedded val entry: NewsSectionPostCached,
    @Relation(parentColumn = "postId", entityColumn = "id", entity = NewsPostCached::class)
    val post: NewsPostSummaryCached,
)

data class NewsSectionWithPostsCached(
    @Embedded val section: NewsSectionCached,
    @Relation(parentColumn = "id", entityColumn = "sectionId", entity = NewsSectionPostCached::class)
    val entries: List<NewsSectionEntryCached>,
)
