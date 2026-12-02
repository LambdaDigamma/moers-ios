package com.lambdadigamma.moersfestival.notifications

import com.lambdadigamma.events.domain.RefreshEventsUseCase
import com.lambdadigamma.map.domain.usecase.RefreshFestivalMapUseCase
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceUntilIdle
import org.junit.jupiter.api.Test
import java.io.IOException
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

class PushContentRefresherTest {

    private val scope = TestScope(StandardTestDispatcher())
    private val eventRefreshes = mutableListOf<Boolean>()
    private val mapRefreshes = mutableListOf<Boolean>()
    private val refresher = PushContentRefresher(
        refreshEventsUseCase = RefreshEventsUseCase { force -> eventRefreshes += force; Result.success(Unit) },
        refreshFestivalMapUseCase = RefreshFestivalMapUseCase { force -> mapRefreshes += force; Result.success(Unit) },
        scope = scope,
    )

    @Test
    fun `a push naming events revalidates the program in the scope, not on the caller's thread`() {
        val job = refresher.refresh("events")

        assertTrue(eventRefreshes.isEmpty(), "returns before the refresh runs")
        scope.advanceUntilIdle()

        assertEquals(listOf(true), eventRefreshes)
        assertTrue(mapRefreshes.isEmpty())
        assertTrue(job!!.isCompleted)
    }

    @Test
    fun `a push naming maps revalidates the map layers`() {
        refresher.refresh("maps")
        scope.advanceUntilIdle()

        assertEquals(listOf(true), mapRefreshes)
        assertTrue(eventRefreshes.isEmpty())
    }

    @Test
    fun `a push naming nothing known starts no refresh`() {
        assertNull(refresher.refresh(null))
        assertNull(refresher.refresh("news"))
    }

    @Test
    fun `a failed refresh is logged, not thrown`() {
        val failing = PushContentRefresher(
            refreshEventsUseCase = { Result.failure(IOException("offline")) },
            refreshFestivalMapUseCase = { Result.success(Unit) },
            scope = scope,
        )

        val job = failing.refresh("events")!!
        scope.advanceUntilIdle()

        assertTrue(job.isCompleted)
        assertFalse(job.isCancelled)
    }
}
