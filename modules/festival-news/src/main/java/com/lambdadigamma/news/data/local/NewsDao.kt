package com.lambdadigamma.news.data.local

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.Query
import androidx.room.Transaction
import androidx.room.Upsert
import kotlinx.coroutines.flow.Flow

@Dao
interface NewsDao {

    /** The blocks of the news tab's page, in order. */
    @Transaction
    @Query("SELECT * FROM news_blocks ORDER BY position ASC")
    fun getPage(): Flow<List<NewsBlockWithPostsCached>>

    @Query("SELECT * FROM news_posts WHERE id = :postId")
    fun getPost(postId: Int): Flow<NewsPostCached?>

    /** Replaces the page; bodies of posts that stay on it are kept. */
    @Transaction
    suspend fun replacePage(
        blocks: List<NewsBlockCached>,
        posts: List<NewsPostSummaryCached>,
        entries: List<NewsBlockPostCached>,
    ) {
        deleteBlocks()
        upsertPostSummaries(posts)
        insertBlocks(blocks)
        insertEntries(entries)
        deletePostsOutsidePage()
    }

    @Upsert
    suspend fun upsertPost(post: NewsPostCached)

    @Upsert(entity = NewsPostCached::class)
    suspend fun upsertPostSummaries(posts: List<NewsPostSummaryCached>)

    @Insert
    suspend fun insertBlocks(blocks: List<NewsBlockCached>)

    @Insert
    suspend fun insertEntries(entries: List<NewsBlockPostCached>)

    @Query("DELETE FROM news_posts WHERE id = :postId")
    suspend fun deletePost(postId: Int)

    @Query("DELETE FROM news_blocks")
    suspend fun deleteBlocks()

    @Query("DELETE FROM news_posts WHERE id NOT IN (SELECT postId FROM news_block_posts)")
    suspend fun deletePostsOutsidePage()
}
