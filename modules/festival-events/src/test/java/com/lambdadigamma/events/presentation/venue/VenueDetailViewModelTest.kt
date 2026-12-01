package com.lambdadigamma.events.presentation.venue

import com.lambdadigamma.events.data.EventRepository
import com.lambdadigamma.events.domain.Venue
import io.mockk.coEvery
import io.mockk.coVerify
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.flowOf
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
import kotlin.test.assertNull

@OptIn(ExperimentalCoroutinesApi::class)
class VenueDetailViewModelTest {

    private val dispatcher = UnconfinedTestDispatcher()
    private val stored = MutableStateFlow<Venue?>(null)
    private val repository = mockk<EventRepository>(relaxed = true) {
        every { venue(3) } returns stored
        every { eventsAtVenue(3) } returns flowOf(emptyList())
    }

    @BeforeEach
    fun setUp() = Dispatchers.setMain(dispatcher)

    @AfterEach
    fun tearDown() = Dispatchers.resetMain()

    @Test
    fun `a venue that is not stored loads the program once`() = runTest(dispatcher) {
        coEvery { repository.refresh(true) } coAnswers { stored.value = venue() }

        val state = VenueDetailViewModel(repository, placeId = 3).also { advanceUntilIdle() }.uiState.value

        coVerify(exactly = 1) { repository.refresh(force = true) }
        assertEquals("Festivalhalle", state.place?.name)
        assertNull(state.isError)
    }

    @Test
    fun `a stored venue does not load the program`() = runTest(dispatcher) {
        stored.value = venue()

        VenueDetailViewModel(repository, placeId = 3).also { advanceUntilIdle() }

        coVerify(exactly = 0) { repository.refresh(any()) }
    }

    @Test
    fun `a failed load shows its error until the venue is stored`() = runTest(dispatcher) {
        val failure = IOException("offline")
        coEvery { repository.refresh(any()) } throws failure
        val viewModel = VenueDetailViewModel(repository, placeId = 3).also { advanceUntilIdle() }

        assertEquals(failure, viewModel.uiState.value.isError)
        assertNull(viewModel.uiState.value.place)

        stored.value = venue()
        advanceUntilIdle()

        assertEquals("Festivalhalle", viewModel.uiState.value.place?.name)
        assertNull(viewModel.uiState.value.isError)
    }

    private fun venue() = Venue(
        id = 3,
        name = "Festivalhalle",
        streetName = null,
        streetNumber = null,
        addressAddition = null,
        postalCode = null,
        postalTown = "Moers",
        latitude = 51.44,
        longitude = 6.62,
        image = null,
    )
}
