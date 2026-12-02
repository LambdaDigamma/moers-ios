package com.lambdadigamma.events.presentation.venue

import com.lambdadigamma.events.data.EventRepository
import com.lambdadigamma.events.domain.Venue
import com.lambdadigamma.pages.content.Picture
import io.mockk.coEvery
import io.mockk.coVerify
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.CompletableDeferred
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
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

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

    @Test
    fun `a retry after a failed load loads the program again`() = runTest(dispatcher) {
        coEvery { repository.refresh(any()) } throws IOException("offline")
        val viewModel = VenueDetailViewModel(repository, placeId = 3).also { advanceUntilIdle() }
        val response = CompletableDeferred<Unit>()
        coEvery { repository.refresh(true) } coAnswers { response.await(); stored.value = venue() }

        viewModel.acceptIntent(VenueDetailIntent.Retry)

        assertTrue(viewModel.uiState.value.isLoading)
        assertNull(viewModel.uiState.value.isError)

        response.complete(Unit)
        advanceUntilIdle()

        coVerify(exactly = 2) { repository.refresh(force = true) }
        assertFalse(viewModel.uiState.value.isLoading)
        assertEquals("Festivalhalle", viewModel.uiState.value.place?.name)
    }

    @Test
    fun `a venue missing after a successful load is not found`() = runTest(dispatcher) {
        val state = VenueDetailViewModel(repository, placeId = 3).also { advanceUntilIdle() }.uiState.value

        assertFalse(state.isLoading)
        assertNull(state.place)
        assertNull(state.isError)
    }

    @Test
    fun `the venue's picture reaches the screen`() = runTest(dispatcher) {
        val picture = Picture(
            url = "https://www.moers-festival.de/venue.jpg",
            width = 1200,
            height = 800,
            alt = "The festival hall",
            credits = "Photo: Jane Doe",
        )
        stored.value = venue().copy(image = picture)

        val state = VenueDetailViewModel(repository, placeId = 3).also { advanceUntilIdle() }.uiState.value

        assertEquals(picture, state.place?.image)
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
