package com.lambdadigamma.news.presentation.list

import app.cash.turbine.test
import com.lambdadigamma.core.refresh.FakeRefreshMetadataStore
import com.lambdadigamma.core.refresh.RefreshMetadataKey
import com.lambdadigamma.core.refresh.RefreshMetadataStore
import com.lambdadigamma.news.data.FakeNewsApi
import com.lambdadigamma.news.data.NewsRepository
import com.lambdadigamma.news.data.local.NewsBlockCached
import com.lambdadigamma.news.data.local.NewsBlockEntryCached
import com.lambdadigamma.news.data.local.NewsBlockPostCached
import com.lambdadigamma.news.data.local.NewsBlockWithPostsCached
import com.lambdadigamma.news.data.local.NewsDao
import com.lambdadigamma.news.data.local.NewsPostSummaryCached
import com.lambdadigamma.news.data.toDomain
import com.lambdadigamma.news.domain.NewsLayout
import com.lambdadigamma.news.domain.PageBlock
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
    fun `should keep the cached page and emit refresh error when refresh fails`() = runTest(dispatcher) {
        val cachedPage = listOf(storedSection(postId = 1))
        val throwable = IOException("Network unavailable")
        val lastSuccessfulRefresh = Date(123_456L)
        val objectUnderTest = buildViewModel(
            page = cachedPage,
            refreshFailure = throwable,
            refreshMetadataStore = FakeRefreshMetadataStore(
                mutableMapOf(RefreshMetadataKey.NEWS to lastSuccessfulRefresh),
            ),
        )
        advanceUntilIdle()

        objectUnderTest.event.test {
            objectUnderTest.acceptIntent(NewsListIntent.RefreshNews(force = true))
            advanceUntilIdle()

            assertEquals(cachedPage.toDomain(), objectUnderTest.uiState.value.blocks)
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
        val cachedPage = listOf(storedSection(postId = 1))
        val throwable = IOException("Network unavailable")
        val objectUnderTest = buildViewModel(
            page = cachedPage,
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
    fun `should expose retryable error when refresh fails without a cached page`() = runTest(dispatcher) {
        val throwable = IOException("Network unavailable")
        val objectUnderTest = buildViewModel(
            page = emptyList(),
            refreshFailure = throwable,
        )
        advanceUntilIdle()

        objectUnderTest.event.test {
            objectUnderTest.acceptIntent(NewsListIntent.RefreshNews(force = true))
            advanceUntilIdle()

            assertEquals(emptyList(), objectUnderTest.uiState.value.blocks)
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
            every { page() } returns MutableStateFlow(emptyList())
            coEvery { refreshPage(false) } coAnswers { unforcedResponse.await() }
            coEvery { refreshPage(true) } coAnswers { forcedResponse.await() }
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
        coVerify(exactly = 1) { repository.refreshPage(true) }
    }

    @Test
    fun `an unforced refresh during a forced one does not start another`() = runTest(dispatcher) {
        val forcedResponse = CompletableDeferred<Unit>()
        val repository = mockk<NewsRepository> {
            every { page() } returns MutableStateFlow(emptyList())
            coEvery { refreshPage(true) } coAnswers { forcedResponse.await() }
        }
        val objectUnderTest = NewsViewModel(repository, FakeRefreshMetadataStore())

        objectUnderTest.acceptIntent(NewsListIntent.RefreshNews(force = true))
        objectUnderTest.acceptIntent(NewsListIntent.RefreshNews(force = false))
        advanceUntilIdle()

        assertTrue(objectUnderTest.uiState.value.isRefreshing)
        coVerify(exactly = 0) { repository.refreshPage(false) }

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
        val objectUnderTest = buildViewModel(page = stored, refreshFailure = IOException("offline"))
        advanceUntilIdle()

        assertEquals(
            listOf(NewsLayout.Hero, NewsLayout.Videos, NewsLayout.List, NewsLayout.Grid, NewsLayout.List),
            objectUnderTest.uiState.value.blocks.map { assertIs<PageBlock.Section>(it).section.layout },
        )
    }

    @Test
    fun `a cached page of text only is kept when a refresh fails`() = runTest(dispatcher) {
        val text = NewsBlockWithPostsCached(
            block = NewsBlockCached(
                id = "welcome",
                position = 0,
                type = "Text",
                title = "Willkommen",
                text = """{"type":"doc","content":[]}""",
            ),
            entries = emptyList(),
        )
        val objectUnderTest = buildViewModel(page = listOf(text), refreshFailure = IOException("offline"))
        advanceUntilIdle()

        objectUnderTest.event.test {
            objectUnderTest.acceptIntent(NewsListIntent.RefreshNews(force = true))
            advanceUntilIdle()

            assertEquals("Willkommen", assertIs<PageBlock.Text>(objectUnderTest.uiState.value.blocks.single()).heading)
            assertNull(objectUnderTest.uiState.value.isError)
            assertIs<NewsListEvents.ShowRefreshError>(awaitItem())
        }
    }

    @Test
    fun `a banner that leads to a page asks to show it`() = runTest(dispatcher) {
        val objectUnderTest = buildViewModel(page = emptyList(), refreshFailure = IOException("offline"))

        objectUnderTest.event.test {
            objectUnderTest.acceptIntent(NewsListIntent.ShowPage(id = "arrival", title = "Anreise"))
            advanceUntilIdle()

            assertEquals(NewsListEvents.ShowPage(id = "arrival", title = "Anreise"), awaitItem())
        }
    }

    private fun buildViewModel(
        page: List<NewsBlockWithPostsCached>,
        refreshFailure: Exception,
        refreshMetadataStore: RefreshMetadataStore = FakeRefreshMetadataStore(),
    ): NewsViewModel {
        val dao = mockk<NewsDao>(relaxed = true) {
            every { getPage() } returns MutableStateFlow(page)
        }
        val api = FakeNewsApi(failure = refreshFailure)

        return NewsViewModel(
            repository = NewsRepository(api.both(), api.pages(), dao, refreshMetadataStore),
            refreshMetadataStore = refreshMetadataStore,
        )
    }

    private fun storedSection(
        postId: Int,
        sectionId: String = "latest",
        layout: String = "List",
        position: Int = 0,
    ) = NewsBlockWithPostsCached(
        block = NewsBlockCached(
            id = sectionId,
            position = position,
            type = "Section",
            title = "News",
            layout = layout,
        ),
        entries = listOf(
            NewsBlockEntryCached(
                entry = NewsBlockPostCached(blockId = sectionId, postId = postId, position = 0),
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
