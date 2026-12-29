package com.lambdadigamma.rubbish

import android.content.Context
import androidx.datastore.core.DataStore
import com.lambdadigamma.core.extensions.resultOf
import com.lambdadigamma.rubbish.notifications.RubbishReminders
import com.lambdadigamma.rubbish.settings.RubbishSettings
import com.lambdadigamma.rubbish.source.RubbishApi
import com.lambdadigamma.rubbish.widget.RubbishWidget
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import java.time.Clock
import java.time.Duration
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId
import java.time.ZonedDateTime
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class RubbishRepository internal constructor(
    private val api: RubbishApi,
    private val rubbishDao: RubbishDao,
    private val dataStore: DataStore<RubbishSettings>,
    private val clock: Clock,
    private val replaceReminders: suspend (Long?, List<Reminder>, Boolean) -> Unit,
    private val updateWidgets: suspend () -> Unit,
) {
    @Inject
    constructor(
        @ApplicationContext context: Context,
        api: RubbishApi,
        rubbishDao: RubbishDao,
    ) : this(
        api, rubbishDao, context.rubbishSettingsDataStore, Clock.system(BERLIN),
        RubbishReminders(context)::replace, { RubbishWidget.updateAll(context) },
    )

    // Dashboard, calendar, picker and worker share a single selection and pickup table.
    private val updates = Mutex()
    private var loadedOn: LocalDate? = null

    val streets: Flow<List<RubbishCollectionStreet>> = rubbishDao.observeStreets().map { rows ->
        rows.filter { it.year == LocalDate.now(clock).year }
    }
    val currentStreet = dataStore.data.map { it.activeStreet }
    val needsConfirmation = dataStore.data.map { it.streetNeedsConfirmation }
    val reminderEnabled = dataStore.data.map { it.remindersEnabled && it.activeStreet != null }
    val reminderTime = dataStore.data.map { settings ->
        settings.reminderTime.takeIf { settings.hasReminderTime() }
    }

    val upcomingPickups: Flow<List<RubbishCollectionItem>> =
        combine(currentStreet, rubbishDao.observeCollectionItems()) { selected, items ->
            val today = LocalDate.now(clock)
            if (selected == null) emptyList() else items.filter { it.localDate?.isBefore(today) == false }
        }

    suspend fun streetToConfirm(): String? = dataStore.data.first()
        .takeIf { it.streetNeedsConfirmation }?.rubbishCollectionStreet?.name

    suspend fun refreshStreets(force: Boolean = false): Result<Unit> = resultOf {
        updates.withLock { loadRegister(force) }
    }

    private suspend fun loadRegister(force: Boolean = false): List<RubbishCollectionStreet> {
        val today = LocalDate.now(clock)
        if (!force && loadedOn == today) return streets.first()

        val register = api.streets().data
        require(register.isNotEmpty() && register.all { it.year == today.year && it.id > 0 && it.name.isNotBlank() })
        require(register.distinctBy { it.id }.size == register.size)

        val saved = dataStore.data.first().activeStreet
        if (saved != null) {
            val previous = rubbishDao.observeStreets().first().find { it.id.toLong() == saved.id }
            val match = saved.resolve(register, previous)
            if (match == null) {
                dataStore.updateData { it.toBuilder().setStreetNeedsConfirmation(true).build() }
                replaceReminders(null, emptyList(), true)
                updateWidgets()
            } else {
                saveStreet(match)
            }
        }
        rubbishDao.replaceStreets(register)
        loadedOn = today
        return register
    }

    /** Fetch and validate first. A failed switch must leave the previous calendar usable. */
    suspend fun setStreet(street: RubbishCollectionStreet): Result<Unit> = resultOf {
        updates.withLock {
            val active = requireNotNull(street.toSavedStreet().resolve(loadRegister()))
            loadPickups(active)
        }
    }

    suspend fun refreshPickups(): Result<Unit> = resultOf {
        updates.withLock {
            if (dataStore.data.first().activeStreet == null) return@withLock
            val register = loadRegister()
            val active = dataStore.data.first().activeStreet?.resolve(register) ?: return@withLock
            loadPickups(active)
        }
    }

    private suspend fun loadPickups(street: RubbishCollectionStreet) {
        val items = api.pickups(street.id.toLong()).data
        // Gson can produce null for an unknown enum, even for a non-null Kotlin field.
        items.forEach {
            requireNotNull(it.localDate)
            requireNotNull(it.type)
        }
        val changedStreet = dataStore.data.first().activeStreet?.id != street.id.toLong()
        rubbishDao.replaceCollectionItems(items.map { it.copy(id = 0) })
        saveStreet(street)
        rescheduleReminders(clearPosted = changedStreet)
        updateWidgets()
    }

    private suspend fun saveStreet(street: RubbishCollectionStreet) {
        dataStore.updateData {
            it.toBuilder()
                .setRubbishCollectionStreet(street.toSavedStreet())
                .setStreetNeedsConfirmation(false)
                .build()
        }
    }

    suspend fun setRemindersEnabled(enabled: Boolean) = updates.withLock {
        dataStore.updateData { it.toBuilder().setRemindersEnabled(enabled).build() }
        rescheduleReminders(clearPosted = !enabled)
    }

    suspend fun setReminderTime(hours: Int, minutes: Int) = updates.withLock {
        val time = RubbishSettings.RubbishReminderTime.newBuilder()
            .setHours(hours)
            .setMinutes(minutes)
            .build()
        dataStore.updateData { it.toBuilder().setReminderTime(time).build() }
        rescheduleReminders()
    }

    private suspend fun rescheduleReminders(clearPosted: Boolean = false) {
        val settings = dataStore.data.first()
        val streetId = settings.activeStreet?.id
        val time = settings.reminderTime.takeIf { settings.hasReminderTime() }
        val reminders = if (streetId != null && settings.remindersEnabled) {
            reminderSchedule(
                items = rubbishDao.collectionItems(),
                reminderTime = LocalTime.of(time?.hours ?: DEFAULT_REMINDER_HOUR, time?.minutes ?: 0),
                now = ZonedDateTime.now(clock),
            )
        } else emptyList()
        replaceReminders(streetId, reminders, clearPosted)
    }

    data class Reminder(val pickupDay: LocalDate, val types: List<RubbishWasteType>, val delay: Duration)

    companion object {
        const val DEFAULT_REMINDER_HOUR = 20
        val BERLIN: ZoneId = ZoneId.of("Europe/Berlin")

        /** One reminder per pickup day at the configured Moers time on the previous day. */
        fun reminderSchedule(
            items: List<RubbishCollectionItem>,
            reminderTime: LocalTime,
            now: ZonedDateTime,
            zone: ZoneId = BERLIN,
        ): List<Reminder> = items
            .mapNotNull { item -> item.localDate?.let { it to item.type } }
            .groupBy({ it.first }, { it.second })
            .toSortedMap()
            .mapNotNull { (day, types) ->
                val remindAt = day.minusDays(1).atTime(reminderTime).atZone(zone)
                val delay = Duration.between(now, remindAt)
                if (delay.isNegative) null else Reminder(day, types.distinct(), delay)
            }
    }
}
