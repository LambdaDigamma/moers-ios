package com.lambdadigamma.events.presentation.detail

import androidx.lifecycle.SavedStateHandle
import com.lambdadigamma.events.data.EventRepository
import com.lambdadigamma.events.domain.Event
import com.lambdadigamma.events.domain.EventDetail
import com.lambdadigamma.events.domain.ScheduleDisplayMode
import io.mockk.coEvery
import io.mockk.coVerify
import io.mockk.every
import io.mockk.mockk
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
class EventDetailViewModelTest {

    private val dispatcher = UnconfinedTestDispatcher()
    private val stored = MutableStateFlow<EventDetail?>(null)
    private val repository = mockk<EventRepository>(relaxed = true) {
        every { eventDetail(7) } returns stored
    }

    @BeforeEach
    fun setUp() = Dispatchers.setMain(dispatcher)

    @AfterEach
    fun tearDown() = Dispatchers.resetMain()

    @Test
    fun `a stored event is shown without loading the program`() = runTest(dispatcher) {
        stored.value = detail()

        val state = viewModel().also { advanceUntilIdle() }.uiState.value

        assertEquals(7, state.event?.id)
        coVerify(exactly = 0) { repository.refresh(any()) }
    }

    @Test
    fun `an event missing after a successful refresh is not found`() = runTest(dispatcher) {
        val state = viewModel().also { advanceUntilIdle() }.uiState.value

        coVerify(exactly = 1) { repository.refresh(force = true) }
        assertTrue(state.isNotFound)
        assertFalse(state.isLoading)
        assertNull(state.event)
    }

    @Test
    fun `a failed refresh for a missing event is an error`() = runTest(dispatcher) {
        val failure = IOException("offline")
        coEvery { repository.refresh(any()) } throws failure

        val state = viewModel().also { advanceUntilIdle() }.uiState.value

        assertEquals(failure, state.isError)
        assertFalse(state.isLoading)
        assertFalse(state.isNotFound)
    }

    @Test
    fun `an event stored by the refresh is shown`() = runTest(dispatcher) {
        coEvery { repository.refresh(true) } coAnswers { stored.value = detail() }

        val state = viewModel().also { advanceUntilIdle() }.uiState.value

        assertEquals(7, state.event?.id)
        assertFalse(state.isNotFound)
    }

    private fun viewModel() = EventDetailViewModel(
        repository = repository,
        savedStateHandle = SavedStateHandle(),
        eventId = 7,
        eventDetailInitialState = EventDetailUiState(isLoading = true),
    )

    private fun detail() = EventDetail(
        event = Event(
            id = 7,
            title = "Event",
            startDate = null,
            endDate = null,
            scheduleDisplay = ScheduleDisplayMode.DATE_TIME,
            isOpenEnd = false,
            artists = emptyList(),
            venue = null,
            image = null,
            url = null,
            isFavorite = false,
        ),
        body = emptyList(),
    )
}
