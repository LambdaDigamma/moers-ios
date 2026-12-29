package com.lambdadigamma.news.presentation.detail

import com.lambdadigamma.core.refresh.FakeRefreshMetadataStore
import com.lambdadigamma.news.data.FakeNewsApi
import com.lambdadigamma.news.data.NewsRepository
import com.lambdadigamma.news.data.local.NewsDao
import com.lambdadigamma.news.data.local.NewsPostCached
import com.lambdadigamma.news.domain.NewsArticle
import com.lambdadigamma.news.domain.NewsKind
import com.lambdadigamma.news.domain.NewsPost
import com.lambdadigamma.pages.content.BodyBlock
import io.mockk.coEvery
import io.mockk.coVerify
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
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
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

@OptIn(ExperimentalCoroutinesApi::class)
class PostDetailViewModelTest {

    private val dispatcher = UnconfinedTestDispatcher()
    private val stored = MutableStateFlow<NewsArticle?>(null)
    private val repository = mockk<NewsRepository>(relaxed = true) {
        every { article(7) } returns stored
    }

    @BeforeEach
    fun setUp() = Dispatchers.setMain(dispatcher)

    @AfterEach
    fun tearDown() = Dispatchers.resetMain()

    @Test
    fun `a post that is not stored shows a spinner until it is loaded`() = runTest(dispatcher) {
        val response = CompletableDeferred<Unit>()
        coEvery { repository.refreshArticle(7) } coAnswers { response.await(); stored.value = article(body = emptyList()) }
        val viewModel = PostDetailViewModel(repository, postId = 7)

        assertTrue(viewModel.uiState.value.isLoading)
        assertNull(viewModel.uiState.value.article)

        response.complete(Unit)
        advanceUntilIdle()

        assertFalse(viewModel.uiState.value.isLoading)
        assertEquals("Post 7", viewModel.uiState.value.article?.post?.title)
        assertFalse(viewModel.uiState.value.isNotFound)
    }

    @Test
    fun `a failed load shows its error and a retry loads the post again`() = runTest(dispatcher) {
        coEvery { repository.refreshArticle(7) } throws IOException("offline")
        val viewModel = PostDetailViewModel(repository, postId = 7).also { advanceUntilIdle() }

        assertEquals("offline", viewModel.uiState.value.isError?.message)
        assertFalse(viewModel.uiState.value.isLoading)

        coEvery { repository.refreshArticle(7) } coAnswers { stored.value = article(body = emptyList()) }
        viewModel.acceptIntent(PostDetailIntent.Retry)
        advanceUntilIdle()

        coVerify(exactly = 2) { repository.refreshArticle(7) }
        assertNull(viewModel.uiState.value.isError)
        assertEquals("Post 7", viewModel.uiState.value.article?.post?.title)
    }

    @Test
    fun `a stored post with its body keeps showing when loading its current version fails`() = runTest(dispatcher) {
        stored.value = article(body = emptyList())
        coEvery { repository.refreshArticle(7) } throws IOException("offline")

        val state = PostDetailViewModel(repository, postId = 7).also { advanceUntilIdle() }.uiState.value

        assertEquals("Post 7", state.article?.post?.title)
        assertNull(state.isError)
    }

    @Test
    fun `a post deleted by a page refresh after loading is not found instead of loading forever`() = runTest(dispatcher) {
        coEvery { repository.refreshArticle(7) } coAnswers { stored.value = article(body = emptyList()) }
        val viewModel = PostDetailViewModel(repository, postId = 7).also { advanceUntilIdle() }
        assertEquals("Post 7", viewModel.uiState.value.article?.post?.title)

        stored.value = null
        advanceUntilIdle()

        assertTrue(viewModel.uiState.value.isNotFound)
        assertFalse(viewModel.uiState.value.isLoading)

        viewModel.acceptIntent(PostDetailIntent.Retry)
        advanceUntilIdle()

        assertEquals("Post 7", viewModel.uiState.value.article?.post?.title)
        assertFalse(viewModel.uiState.value.isNotFound)
    }

    @Test
    fun `a stored post the server no longer has is not found, not a failing retry`() = runTest(dispatcher) {
        val row = MutableStateFlow<NewsPostCached?>(
            NewsPostCached(
                id = 1,
                kind = "Article",
                title = "Post 1",
                summary = null,
                publishedAt = null,
                image = null,
                video = null,
                url = "https://moers-festival.de/news/1",
                body = "[]",
            ),
        )
        val dao = mockk<NewsDao>(relaxed = true) {
            every { getPost(1) } returns row
            coEvery { deletePost(1) } coAnswers { row.value = null }
        }
        val api = FakeNewsApi()
        val realRepository = NewsRepository(api.both(), api.pages(), dao, FakeRefreshMetadataStore())

        val viewModel = PostDetailViewModel(realRepository, postId = 1).also { advanceUntilIdle() }

        assertTrue(viewModel.uiState.value.isNotFound)
        assertNull(viewModel.uiState.value.article)
        assertNull(viewModel.uiState.value.isError)
        assertFalse(viewModel.uiState.value.isLoading)
    }

    private fun article(body: List<BodyBlock>?) = NewsArticle(
        post = NewsPost(
            id = 7,
            kind = NewsKind.Article,
            title = "Post 7",
            summary = "Summary",
            publishedAt = null,
            image = null,
            video = null,
            url = "https://moers-festival.de/news/7",
        ),
        body = body,
    )
}
