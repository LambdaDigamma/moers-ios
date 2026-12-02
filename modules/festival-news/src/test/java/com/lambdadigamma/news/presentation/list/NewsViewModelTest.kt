package com.lambdadigamma.news.presentation.list

import app.cash.turbine.test
import com.lambdadigamma.core.refresh.FakeRefreshMetadataStore
import com.lambdadigamma.core.refresh.RefreshMetadataKey
import com.lambdadigamma.core.refresh.RefreshMetadataStore
import com.lambdadigamma.news.data.FakeNewsApi
import com.lambdadigamma.news.data.NewsRepository
import com.lambdadigamma.news.data.local.NewsDao
import com.lambdadigamma.news.data.local.NewsSectionCached
import com.lambdadigamma.news.data.local.NewsSectionEntryCached
import com.lambdadigamma.news.data.local.NewsSectionPostCached
import com.lambdadigamma.news.data.local.NewsPostSummaryCached
import com.lambdadigamma.news.data.local.NewsSectionWithPostsCached
import com.lambdadigamma.news.data.toDomain
import com.lambdadigamma.news.domain.NewsFeed
import com.lambdadigamma.news.domain.NewsLayout
import io.mockk.coEvery
import io.mockk.coVerify
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.jupiter.api.AfterEach
import org.junit.jupiter.api.BeforeEach
import org.junit.jupiter.api.Test
import java.io.IOException
import java.util.Date
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.test.assertTrue

@OptIn(ExperimentalCoroutinesApi::class)
class NewsViewModelTest {

    private val dispatcher = UnconfinedTestDispatcher()

    @BeforeEach
    fun setUp() {
        Dispatchers.setMain(dispatcher)
    }

    @AfterEach
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `should keep cached posts and emit refresh error when refresh fails`() = runTest(dispatcher) {
        val cachedPosts = listOf(storedSection(postId = 1))
        val throwable = IOException("Network unavailable")
        val lastSuccessfulRefresh = Date(123_456L)
        val objectUnderTest = buildViewModel(
            posts = cachedPosts,
            refreshFailure = throwable,
            refreshMetadataStore = FakeRefreshMetadataStore(
                mutableMapOf(RefreshMetadataKey.NEWS to lastSuccessfulRefresh),
            ),
        )
        advanceUntilIdle()

        objectUnderTest.event.test {
            objectUnderTest.acceptIntent(NewsListIntent.RefreshNews(force = true))
            advanceUntilIdle()

            assertEquals(cachedPosts.toDomain(), objectUnderTest.uiState.value.feed)
            assertFalse(objectUnderTest.uiState.value.isRefreshing)
            assertNull(objectUnderTest.uiState.value.isError)
            assertEquals(
                NewsListEvents.ShowRefreshError(throwable, lastSuccessfulRefresh),
                awaitItem(),
            )
            expectNoEvents()
        }
    }

    @Test
    fun `should emit refresh error without timestamp when timestamp read fails`() = runTest(dispatcher) {
        val cachedPosts = listOf(storedSection(postId = 1))
        val throwable = IOException("Network unavailable")
        val objectUnderTest = buildViewModel(
            posts = cachedPosts,
            refreshFailure = throwable,
            refreshMetadataStore = FakeRefreshMetadataStore(
                readFailure = IOException("DataStore unavailable"),
            ),
        )
        advanceUntilIdle()

        objectUnderTest.event.test {
            objectUnderTest.acceptIntent(NewsListIntent.RefreshNews(force = true))
            advanceUntilIdle()

            val event = assertIs<NewsListEvents.ShowRefreshError>(awaitItem())
            assertEquals(throwable, event.throwable)
            assertNull(event.lastSuccessfulRefresh)
            expectNoEvents()
        }
    }

    @Test
    fun `should expose retryable error when refresh fails without cached posts`() = runTest(dispatcher) {
        val throwable = IOException("Network unavailable")
        val objectUnderTest = buildViewModel(
            posts = emptyList(),
            refreshFailure = throwable,
        )
        advanceUntilIdle()

        objectUnderTest.event.test {
            objectUnderTest.acceptIntent(NewsListIntent.RefreshNews(force = true))
            advanceUntilIdle()

            assertEquals(emptyList(), objectUnderTest.uiState.value.feed.sections)
            assertFalse(objectUnderTest.uiState.value.isRefreshing)
            assertEquals(throwable, objectUnderTest.uiState.value.isError)
            expectNoEvents()
        }
    }

    @Test
    fun `pull to refresh during the first refresh keeps the spinner until the forced refresh ends`() = runTest(dispatcher) {
        val unforcedResponse = CompletableDeferred<Unit>()
        val forcedResponse = CompletableDeferred<Unit>()
        val repository = mockk<NewsRepository> {
            every { feed() } returns MutableStateFlow(NewsFeed())
            coEvery { refreshFeed(false) } coAnswers { unforcedResponse.await() }
            coEvery { refreshFeed(true) } coAnswers { forcedResponse.await() }
        }
        val objectUnderTest = NewsViewModel(repository, FakeRefreshMetadataStore())

        objectUnderTest.acceptIntent(NewsListIntent.RefreshNews(force = false))
        objectUnderTest.acceptIntent(NewsListIntent.RefreshNews(force = true))
        unforcedResponse.complete(Unit)
        advanceUntilIdle()

        assertTrue(objectUnderTest.uiState.value.isRefreshing)

        forcedResponse.complete(Unit)
        advanceUntilIdle()

        assertFalse(objectUnderTest.uiState.value.isRefreshing)
        coVerify(exactly = 1) { repository.refreshFeed(true) }
    }

    @Test
    fun `an unforced refresh during a forced one does not start another`() = runTest(dispatcher) {
        val forcedResponse = CompletableDeferred<Unit>()
        val repository = mockk<NewsRepository> {
            every { feed() } returns MutableStateFlow(NewsFeed())
            coEvery { refreshFeed(true) } coAnswers { forcedResponse.await() }
        }
        val objectUnderTest = NewsViewModel(repository, FakeRefreshMetadataStore())

        objectUnderTest.acceptIntent(NewsListIntent.RefreshNews(force = true))
        objectUnderTest.acceptIntent(NewsListIntent.RefreshNews(force = false))
        advanceUntilIdle()

        assertTrue(objectUnderTest.uiState.value.isRefreshing)
        coVerify(exactly = 0) { repository.refreshFeed(false) }

        forcedResponse.complete(Unit)
        advanceUntilIdle()

        assertFalse(objectUnderTest.uiState.value.isRefreshing)
    }

    @Test
    fun `each section keeps its layout, an unknown stored one becomes a list`() = runTest(dispatcher) {
        val stored = listOf("Hero", "Videos", "List", "Grid", "Carousel").mapIndexed { position, layout ->
            storedSection(
                postId = position + 1,
                sectionId = "section-$position",
                layout = layout,
                position = position,
            )
        }
        val objectUnderTest = buildViewModel(posts = stored, refreshFailure = IOException("offline"))
        advanceUntilIdle()

        assertEquals(
            listOf(NewsLayout.Hero, NewsLayout.Videos, NewsLayout.List, NewsLayout.Grid, NewsLayout.List),
            objectUnderTest.uiState.value.feed.sections.map { it.layout },
        )
    }

    private fun buildViewModel(
        posts: List<NewsSectionWithPostsCached>,
        refreshFailure: Exception,
        refreshMetadataStore: RefreshMetadataStore = FakeRefreshMetadataStore(),
    ): NewsViewModel {
        val dao = mockk<NewsDao>(relaxed = true) {
            every { getFeed() } returns MutableStateFlow(posts)
        }

        return NewsViewModel(
            repository = NewsRepository(FakeNewsApi(failure = refreshFailure).both(), dao, refreshMetadataStore),
            refreshMetadataStore = refreshMetadataStore,
        )
    }

    private fun storedSection(
        postId: Int,
        sectionId: String = "latest",
        layout: String = "List",
        position: Int = 0,
    ) = NewsSectionWithPostsCached(
        section = NewsSectionCached(
            id = sectionId,
            position = position,
            layout = layout,
            title = "News",
            linkTitle = null,
            linkUrl = null,
        ),
        entries = listOf(
            NewsSectionEntryCached(
                entry = NewsSectionPostCached(sectionId = sectionId, postId = postId, position = 0),
                post = NewsPostSummaryCached(
                    id = postId,
                    kind = "Article",
                    title = "Post $postId",
                    summary = "Summary $postId",
                    publishedAt = postId * 1_000L,
                    image = null,
                    video = null,
                    url = "https://moers-festival.de/news/$postId",
                ),
            ),
        ),
    )
}
