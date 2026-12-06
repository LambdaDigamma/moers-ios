package com.lambdadigamma.news.data.local

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.Query
import androidx.room.Transaction
import androidx.room.Upsert
import kotlinx.coroutines.flow.Flow

@Dao
interface NewsDao {

    @Transaction
    @Query("SELECT * FROM news_sections ORDER BY position ASC")
    fun getFeed(): Flow<List<NewsSectionWithPostsCached>>

    @Query("SELECT * FROM news_posts WHERE id = :postId")
    fun getPost(postId: Int): Flow<NewsPostCached?>

    /** Replaces the feed; bodies of posts that stay in it are kept. */
    @Transaction
    suspend fun replaceFeed(
        sections: List<NewsSectionCached>,
        posts: List<NewsPostSummaryCached>,
        entries: List<NewsSectionPostCached>,
    ) {
        deleteSections()
        upsertPostSummaries(posts)
        insertSections(sections)
        insertEntries(entries)
        deletePostsOutsideFeed()
    }

    @Upsert
    suspend fun upsertPost(post: NewsPostCached)

    @Upsert(entity = NewsPostCached::class)
    suspend fun upsertPostSummaries(posts: List<NewsPostSummaryCached>)

    @Insert
    suspend fun insertSections(sections: List<NewsSectionCached>)

    @Insert
    suspend fun insertEntries(entries: List<NewsSectionPostCached>)

    @Query("DELETE FROM news_posts WHERE id = :postId")
    suspend fun deletePost(postId: Int)

    @Query("DELETE FROM news_sections")
    suspend fun deleteSections()

    @Query("DELETE FROM news_posts WHERE id NOT IN (SELECT postId FROM news_section_posts)")
    suspend fun deletePostsOutsideFeed()
}
