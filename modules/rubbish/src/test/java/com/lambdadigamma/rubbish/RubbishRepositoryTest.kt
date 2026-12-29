package com.lambdadigamma.rubbish

import androidx.datastore.core.DataStore
import com.lambdadigamma.core.DataResponse
import com.lambdadigamma.rubbish.settings.RubbishSettings
import com.lambdadigamma.rubbish.source.RubbishApi
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.async
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.time.Clock
import java.time.Instant
import java.time.LocalDate

class RubbishRepositoryTest {
    private val first = RubbishCollectionStreet(762, "Rheinberger Straße", "1-101,2-104", 2, 1, 3, 5, 6, "Mo", 2027)
    private val second = first.copy(id = 1054, streetAddition = "103-367,106-310")
    private val retired = first.copy(id = 763, streetAddition = "103-367,104-310", year = 2026)
    private val paper = RubbishCollectionItem(date = "2027-01-05", type = RubbishWasteType.PAPER)
    private val plastic = paper.copy(type = RubbishWasteType.PLASTIC)
    private val dao = InMemoryRubbishDao()
    private var register = listOf(first, second)
    private val calls = mutableListOf<Long>()
    private var getItems: suspend (Long) -> List<RubbishCollectionItem> = { id ->
        if (id == first.id.toLong()) listOf(paper) else listOf(plastic)
    }
    private val store = object : DataStore<RubbishSettings> {
        override val data = MutableStateFlow(RubbishSettings.newBuilder().setRemindersEnabled(true).build())
        override suspend fun updateData(transform: suspend (RubbishSettings) -> RubbishSettings): RubbishSettings =
            transform(data.value).also { data.value = it }
    }
    private val api = object : RubbishApi {
        override suspend fun streets() = DataResponse(register)
        override suspend fun pickups(streetId: Long): DataResponse<List<RubbishCollectionItem>> {
            calls.add(streetId)
            return DataResponse(getItems(streetId))
        }
    }
    private var widgetUpdates = 0
    private var clearedNotification = false
    private val schedules = mutableListOf<Pair<Long?, List<RubbishRepository.Reminder>>>()
    private val repository = RubbishRepository(
        api, dao, store,
        Clock.fixed(Instant.parse("2026-12-31T23:00:00Z"), RubbishRepository.BERLIN),
        { id, jobs, clear ->
            schedules.add(id to jobs)
            clearedNotification = clear
        },
        { widgetUpdates++ },
    )

    private fun saved(street: RubbishCollectionStreet, legacy: Boolean = false) {
        val record = if (legacy) {
            RubbishSettings.RubbishCollectionStreet.newBuilder().setId(street.id.toLong()).setName(street.name).build()
        } else street.toSavedStreet()
        store.data.value = store.data.value.toBuilder().setRubbishCollectionStreet(record).build()
    }

    @Test
    fun `retired range pauses reminders until the user selects the correct house number`() = runBlocking {
        saved(retired)
        dao.streets.value = listOf(retired)
        dao.pickups.value = listOf(plastic)
        repository.refreshPickups().getOrThrow()

        assertEquals(listOf(first, second), repository.streets.first())
        assertTrue(calls.isEmpty())
        assertTrue(repository.needsConfirmation.first())
        assertEquals(first.name, repository.streetToConfirm())
        assertNull(repository.currentStreet.first())
        assertTrue(repository.upcomingPickups.first().isEmpty())
        assertTrue(schedules.single().second.isEmpty())
        assertTrue(clearedNotification)
        assertEquals(1, widgetUpdates)

        // House 104 is now in 762. Other houses moved to 1054.
        repository.setStreet(first).getOrThrow()
        assertFalse(repository.needsConfirmation.first())
        assertEquals(first.toSavedStreet(), repository.currentStreet.first())
        assertEquals(listOf(762L), calls)
        assertEquals(listOf(paper), repository.upcomingPickups.first())
        assertEquals(listOf(RubbishWasteType.PAPER), schedules.last().second.single().types)
        assertEquals(2, widgetUpdates)
    }

    @Test
    fun `tour changes keep an unchanged range and store every setting`() = runBlocking {
        saved(first.copy(year = 2026, paperWasteTour = 15, sweeperDay = null))
        repository.refreshPickups().getOrThrow()
        val current = repository.currentStreet.first()!!
        assertEquals(2027, current.year)
        assertEquals(3, current.paperWasteTour)
        assertEquals(6, current.cuttingsWasteTour)
        assertEquals("Mo", current.sweeperDay)
        assertEquals("Rheinberger Straße 1-101,2-104", current.displayName)
        assertEquals(listOf(762L), calls)
    }

    @Test
    fun `legacy selections use the cached range before refreshing the register`() = runBlocking {
        saved(first, legacy = true)
        dao.streets.value = listOf(first.copy(year = 2026, organicWasteTour = 9))
        repository.refreshPickups().getOrThrow()
        assertEquals(first.toSavedStreet(), repository.currentStreet.first())
        assertEquals(listOf(762L), calls)
    }

    @Test
    fun `legacy split street with no range cannot be resolved from its name`() = runBlocking {
        saved(first, legacy = true)
        repository.refreshPickups().getOrThrow()
        assertTrue(repository.needsConfirmation.first())
        assertTrue(calls.isEmpty())
    }

    @Test
    fun `old misformatted range still needs confirmation after cache replacement`() = runBlocking {
        val corrected = first.copy(id = 1057, name = "Asberger Straße", streetAddition = "1-56")
        val old = corrected.copy(streetAddition = "Jan 56", year = 2026)
        saved(old, legacy = true)
        dao.streets.value = listOf(old)
        register = listOf(corrected)
        repository.refreshStreets().getOrThrow()
        repository.refreshStreets(force = true).getOrThrow()
        assertTrue(repository.needsConfirmation.first())
        assertTrue(calls.isEmpty())
        assertEquals("1-56", repository.streets.first().single().streetAddition)
        assertTrue(repository.setStreet(old).isFailure)
        repository.setStreet(corrected).getOrThrow()
        assertEquals("1-56", repository.currentStreet.first()!!.streetAddition)
    }

    @Test
    fun `failed switch keeps the previous street pickups reminders and widget`() = runBlocking {
        repository.setStreet(first).getOrThrow()
        getItems = { throw IOException("offline") }
        assertTrue(repository.setStreet(second).isFailure)
        assertEquals(first.toSavedStreet(), repository.currentStreet.first())
        assertEquals(listOf(paper), repository.upcomingPickups.first())
        assertEquals(762L, schedules.single().first)
        assertEquals(1, widgetUpdates)
    }

    @Test
    fun `empty or wrong year registers and malformed dates cannot erase working data`() = runBlocking {
        repository.setStreet(first).getOrThrow()
        register = emptyList()
        assertTrue(repository.refreshStreets(force = true).isFailure)
        register = listOf(retired)
        assertTrue(repository.refreshStreets(force = true).isFailure)
        getItems = { listOf(paper.copy(date = "invalid")) }
        assertTrue(repository.refreshPickups().isFailure)
        assertEquals(first.toSavedStreet(), repository.currentStreet.first())
        assertEquals(listOf(first, second), repository.streets.first())
        assertEquals(listOf(paper), repository.upcomingPickups.first())
        assertEquals(1, widgetUpdates)
    }

    @Test
    fun `late foreground refresh cannot replace a selection made while it was loading`() = runBlocking {
        repository.setStreet(first).getOrThrow()
        val started = CompletableDeferred<Unit>()
        val finish = CompletableDeferred<Unit>()
        getItems = { id ->
            if (id == first.id.toLong()) {
                started.complete(Unit)
                finish.await()
                listOf(paper)
            } else listOf(plastic)
        }
        val refresh = async { repository.refreshPickups() }
        started.await()
        val change = async { repository.setStreet(second) }
        finish.complete(Unit)
        refresh.await().getOrThrow()
        change.await().getOrThrow()
        assertEquals(second.toSavedStreet(), repository.currentStreet.first())
        assertEquals(listOf(plastic), repository.upcomingPickups.first())
        assertEquals(1054L, schedules.last().first)
    }

    @Test
    fun `one reminder carries both types and disabling reminders cancels it`() = runBlocking {
        getItems = { listOf(paper, plastic, paper) }
        repository.setStreet(first).getOrThrow()
        val reminder = schedules.single().second.single()
        assertEquals(LocalDate.of(2027, 1, 5), reminder.pickupDay)
        assertEquals(listOf(RubbishWasteType.PAPER, RubbishWasteType.PLASTIC), reminder.types)
        repository.setRemindersEnabled(false)
        assertTrue(schedules.last().second.isEmpty())
        assertTrue(clearedNotification)
        assertFalse(repository.reminderEnabled.first())
    }
}
