package com.lambdadigamma.rubbish

import com.lambdadigamma.rubbish.RubbishScheduleViewModel.Companion.toDays
import com.lambdadigamma.rubbish.notifications.RubbishScheduleNotificationWorker
import com.lambdadigamma.rubbish.settings.RubbishSettings
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.Duration
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.LocalTime
import java.time.ZoneId

class RubbishReminderScheduleTest {

    private val zone = ZoneId.of("Europe/Berlin")
    private val now = LocalDateTime.of(2026, 11, 11, 12, 0).atZone(zone)

    private val items = listOf(
        RubbishCollectionItem(date = "2026-11-11", type = RubbishWasteType.RESIDUAL),
        RubbishCollectionItem(date = "2026-11-12", type = RubbishWasteType.PLASTIC),
        RubbishCollectionItem(date = "2026-11-25", type = RubbishWasteType.RESIDUAL),
        RubbishCollectionItem(date = "2026-11-25", type = RubbishWasteType.PAPER),
        RubbishCollectionItem(date = "not a date", type = RubbishWasteType.PAPER),
    )

    @Test
    fun `schedules one reminder per day on the evening before`() {
        val reminders = RubbishRepository.reminderSchedule(items, LocalTime.of(20, 0), now)

        assertEquals(listOf(LocalDate.of(2026, 11, 12), LocalDate.of(2026, 11, 25)), reminders.map { it.pickupDay })
        assertEquals(Duration.ofHours(8), reminders.first().delay)
        assertEquals(listOf(RubbishWasteType.RESIDUAL, RubbishWasteType.PAPER), reminders.last().types)
    }

    @Test
    fun `skips reminders whose time has passed`() {
        val reminders = RubbishRepository.reminderSchedule(items, LocalTime.of(8, 0), now)

        assertEquals(listOf(LocalDate.of(2026, 11, 25)), reminders.map { it.pickupDay })
    }

    @Test
    fun `groups pickups by day`() {
        val days = items.toDays()

        assertEquals(3, days.size)
        assertEquals(listOf(RubbishWasteType.RESIDUAL, RubbishWasteType.PAPER), days.last().types)
    }

    @Test
    fun `a travelling device still schedules the evening before in Berlin across summer time`() {
        val abroad = LocalDateTime.of(2027, 3, 27, 12, 0).atZone(ZoneId.of("America/New_York"))
        val pickup = RubbishCollectionItem(date = "2027-03-29", type = RubbishWasteType.CUTTINGS)
        val reminder = RubbishRepository.reminderSchedule(listOf(pickup), LocalTime.of(20, 0), abroad).single()
        assertEquals(Duration.ofHours(26), reminder.delay)
    }

    @Test
    fun `worker suppresses wrong street delayed disabled and unconfirmed reminders`() {
        val settings = RubbishSettings.newBuilder()
            .setRemindersEnabled(true)
            .setRubbishCollectionStreet(RubbishSettings.RubbishCollectionStreet.newBuilder().setId(225))
            .build()
        val today = LocalDate.of(2027, 1, 5)
        val tomorrow = today.plusDays(1).toEpochDay()
        fun current(s: RubbishSettings, id: Long = 225, day: Long = tomorrow) =
            RubbishScheduleNotificationWorker.isCurrent(s, id, day, today)

        assertTrue(current(settings))
        assertFalse(current(settings, id = 6))
        assertFalse(current(settings, day = today.toEpochDay()))
        assertFalse(current(settings.toBuilder().setRemindersEnabled(false).build()))
        assertFalse(current(settings.toBuilder().setStreetNeedsConfirmation(true).build()))
    }
}
