package com.lambdadigamma.moersfestival.notifications

import androidx.work.ExistingWorkPolicy
import androidx.work.ListenableWorker
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequest
import androidx.work.WorkManager
import com.lambdadigamma.events.domain.RefreshEventsUseCase
import com.lambdadigamma.map.domain.usecase.RefreshFestivalMapUseCase
import io.mockk.mockk
import io.mockk.verify
import kotlinx.coroutines.test.runTest
import org.junit.jupiter.api.Test
import java.io.IOException
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

class PushContentRefresherTest {

    private val scheduled = mutableListOf<PushRefreshContent>()
    private val refresher = PushContentRefresher(scheduler = { scheduled += it })

    private val eventRefreshes = mutableListOf<Boolean>()
    private val mapRefreshes = mutableListOf<Boolean>()

    @Test
    fun `a push naming events or maps schedules their refresh`() {
        assertEquals(PushRefreshContent.Events, refresher.refresh("events"))
        assertEquals(PushRefreshContent.Maps, refresher.refresh("maps"))

        assertEquals(listOf(PushRefreshContent.Events, PushRefreshContent.Maps), scheduled)
    }

    @Test
    fun `a push naming nothing known schedules nothing`() {
        assertNull(refresher.refresh(null))
        assertNull(refresher.refresh("news"))

        assertTrue(scheduled.isEmpty())
    }

    @Test
    fun `each content has its own expedited work that waits for the network`() {
        val request = pushRefreshRequest(PushRefreshContent.Maps)

        assertTrue(request.workSpec.expedited)
        assertEquals(NetworkType.CONNECTED, request.workSpec.constraints.requiredNetworkType)
        assertEquals("maps", request.workSpec.input.getString(PushContentRefreshWorker.KEY_CONTENT))
        assertEquals(PushContentRefreshWorker::class.java.name, request.workSpec.workerClassName)
        assertEquals(
            setOf("push-refresh-events", "push-refresh-maps"),
            PushRefreshContent.entries.map { it.uniqueWorkName }.toSet(),
        )
    }

    @Test
    fun `a newer push replaces the waiting or running refresh of the same content`() {
        val workManager = mockk<WorkManager>(relaxed = true)

        WorkManagerPushRefreshScheduler { workManager }.schedule(PushRefreshContent.Events)

        verify {
            workManager.enqueueUniqueWork(
                "push-refresh-events",
                ExistingWorkPolicy.REPLACE,
                match<OneTimeWorkRequest> { it.workSpec.input.getString(PushContentRefreshWorker.KEY_CONTENT) == "events" },
            )
        }
    }

    @Test
    fun `the work revalidates the program with the server`() = runTest {
        val result = refresh()(PushRefreshContent.Events, runAttemptCount = 0)

        assertEquals(ListenableWorker.Result.success(), result)
        assertEquals(listOf(true), eventRefreshes)
        assertTrue(mapRefreshes.isEmpty())
    }

    @Test
    fun `the work revalidates the map layers with the server`() = runTest {
        refresh()(PushRefreshContent.Maps, runAttemptCount = 0)

        assertEquals(listOf(true), mapRefreshes)
        assertTrue(eventRefreshes.isEmpty())
    }

    @Test
    fun `a failed refresh is retried until the last attempt`() = runTest {
        val failing = refresh(eventsResult = Result.failure(IOException("offline")))

        assertEquals(ListenableWorker.Result.retry(), failing(PushRefreshContent.Events, runAttemptCount = 0))
        assertEquals(
            ListenableWorker.Result.failure(),
            failing(PushRefreshContent.Events, runAttemptCount = PushContentRefresh.MAX_ATTEMPTS - 1),
        )
    }

    private fun refresh(eventsResult: Result<Unit> = Result.success(Unit)) = PushContentRefresh(
        refreshEventsUseCase = RefreshEventsUseCase { force -> eventRefreshes += force; eventsResult },
        refreshFestivalMapUseCase = RefreshFestivalMapUseCase { force -> mapRefreshes += force; Result.success(Unit) },
    )
}
