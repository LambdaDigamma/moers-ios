package com.lambdadigamma.rubbish.notifications

import android.content.Context
import androidx.work.Constraints
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.await
import com.lambdadigamma.rubbish.RubbishRepository
import java.time.Duration
import java.time.LocalDate
import java.time.ZonedDateTime
import java.util.concurrent.TimeUnit

internal class RubbishReminders(private val context: Context) {
    suspend fun replace(streetId: Long?, reminders: List<RubbishRepository.Reminder>, clearPosted: Boolean) {
        val work = WorkManager.getInstance(context)
        work.cancelAllWorkByTag(RubbishScheduleNotificationWorker.TAG).await()
        if (clearPosted) RubbishScheduleNotificationWorker.dismiss(context)
        if (streetId == null) return

        // ENNI can change house-number ranges on 1 January even if the app stays closed.
        val now = ZonedDateTime.now(RubbishRepository.BERLIN)
        val newYear = LocalDate.of(now.year + 1, 1, 1).atStartOfDay(RubbishRepository.BERLIN)
        val rollover = OneTimeWorkRequestBuilder<RubbishYearWorker>()
            .setInitialDelay(Duration.between(now, newYear).toMillis(), TimeUnit.MILLISECONDS)
            .setConstraints(Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build())
            .build()
        work.enqueueUniqueWork("rubbish-calendar-${newYear.year}", ExistingWorkPolicy.KEEP, rollover).await()

        if (reminders.isNotEmpty()) {
            val requests = reminders.map { reminder ->
                OneTimeWorkRequestBuilder<RubbishScheduleNotificationWorker>()
                    .setInitialDelay(reminder.delay.toMillis(), TimeUnit.MILLISECONDS)
                    .setInputData(RubbishScheduleNotificationWorker.inputData(streetId, reminder))
                    .addTag(RubbishScheduleNotificationWorker.TAG)
                    .build()
            }
            work.enqueue(requests).await()
        }
    }
}
