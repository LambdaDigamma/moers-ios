package com.lambdadigamma.news.presentation.page

import com.lambdadigamma.festival.api.generated.models.FestivalV2ScreensNews200Response
import com.lambdadigamma.news.data.FakeNewsApi
import com.lambdadigamma.news.data.NewsRepository
import com.lambdadigamma.news.data.toDomain
import io.mockk.coEvery
import io.mockk.coVerify
import io.mockk.mockk
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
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
class PageViewModelTest {

    private val dispatcher = UnconfinedTestDispatcher()
    private val page = FakeNewsApi.fixture<FestivalV2ScreensNews200Response>("page").data.toDomain()

    @BeforeEach
    fun setUp() {
        Dispatchers.setMain(dispatcher)
    }

    @AfterEach
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `loads the page it was opened with`() = runTest(dispatcher) {
        val api = FakeNewsApi()
        val repository = NewsRepository(api.both(), api.pages(), mockk(relaxed = true), mockk(relaxed = true))

        val viewModel = PageViewModel(repository, FakeNewsApi.ARRIVAL_PAGE_ID).also { advanceUntilIdle() }

        assertEquals(PageUiState(page = page), viewModel.uiState.value)
    }

    @Test
    fun `a page that cannot load shows the error`() = runTest(dispatcher) {
        val failure = IOException("offline")
        val repository = mockk<NewsRepository> {
            coEvery { loadPage(any(), any()) } throws failure
        }

        val viewModel = PageViewModel(repository, FakeNewsApi.ARRIVAL_PAGE_ID).also { advanceUntilIdle() }

        assertEquals(PageUiState(error = failure), viewModel.uiState.value)
    }

    @Test
    fun `pull to refresh revalidates and keeps the page while it runs and when it fails`() = runTest(dispatcher) {
        val failure = IOException("offline")
        val forcedResponse = CompletableDeferred<Unit>()
        val repository = mockk<NewsRepository> {
            coEvery { loadPage(FakeNewsApi.ARRIVAL_PAGE_ID, false) } returns page
            coEvery { loadPage(FakeNewsApi.ARRIVAL_PAGE_ID, true) } coAnswers {
                forcedResponse.await()
                throw failure
            }
        }
        val viewModel = PageViewModel(repository, FakeNewsApi.ARRIVAL_PAGE_ID).also { advanceUntilIdle() }

        viewModel.acceptIntent(PageIntent.Refresh)
        advanceUntilIdle()

        assertTrue(viewModel.uiState.value.isRefreshing)
        assertFalse(viewModel.uiState.value.isLoading)
        assertEquals(page, viewModel.uiState.value.page)
        assertNull(viewModel.uiState.value.error)

        forcedResponse.complete(Unit)
        advanceUntilIdle()

        assertEquals(PageUiState(page = page, error = failure), viewModel.uiState.value)
        coVerify(exactly = 1) { repository.loadPage(FakeNewsApi.ARRIVAL_PAGE_ID, true) }
    }
}
