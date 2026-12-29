package com.lambdadigamma.rubbish.notifications

import android.Manifest
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.work.CoroutineWorker
import androidx.work.Data
import androidx.work.WorkerParameters
import com.lambdadigamma.rubbish.R
import com.lambdadigamma.rubbish.RubbishRepository
import com.lambdadigamma.rubbish.RubbishWasteType
import com.lambdadigamma.rubbish.activeStreet
import com.lambdadigamma.rubbish.labelRes
import com.lambdadigamma.rubbish.rubbishSettingsDataStore
import com.lambdadigamma.rubbish.settings.RubbishSettings
import kotlinx.coroutines.flow.first
import java.time.LocalDate

/**
 * Posts the reminder for the waste types that are collected on the next day.
 */
class RubbishScheduleNotificationWorker(
    context: Context,
    workerParams: WorkerParameters
) : CoroutineWorker(context, workerParams) {

    override suspend fun doWork(): Result {
        val settings = applicationContext.rubbishSettingsDataStore.data.first()
        val streetId = inputData.getLong(STREET_ID, 0)
        val pickupDay = inputData.getLong(PICKUP_DAY, 0)
        val today = LocalDate.now(RubbishRepository.BERLIN)
        if (!isCurrent(settings, streetId, pickupDay, today)) return Result.success()

        val types = inputData.getNullableStringArray(WORKER_DATA_RUBBISH_TYPES_KEY).orEmpty()
            .mapNotNull { it?.let(RubbishWasteType::fromString) }
        if (types.isEmpty()) return Result.failure()
        if (!canPostNotifications(applicationContext)) return Result.success()

        val names = types.joinToString(", ") { applicationContext.getString(it.labelRes()) }
        val openApp = applicationContext.packageManager
            .getLaunchIntentForPackage(applicationContext.packageName)
            ?.let { intent ->
                PendingIntent.getActivity(
                    applicationContext,
                    0,
                    intent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                )
            }

        val notification = NotificationCompat.Builder(applicationContext, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_baseline_recycling_24)
            .setContentTitle(applicationContext.getString(R.string.rubbish_notification_title))
            .setContentText(applicationContext.getString(R.string.notification_rubbish_content, names))
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setContentIntent(openApp)
            .setAutoCancel(true)
            .build()

        try {
            NotificationManagerCompat.from(applicationContext).notify(NOTIFICATION_ID, notification)
        } catch (_: SecurityException) {
            // The permission was revoked after the check.
        }
        return Result.success()
    }

    companion object {

        fun inputData(streetId: Long, reminder: RubbishRepository.Reminder): Data = Data.Builder()
            .putLong(STREET_ID, streetId)
            .putLong(PICKUP_DAY, reminder.pickupDay.toEpochDay())
            .putStringArray(WORKER_DATA_RUBBISH_TYPES_KEY, reminder.types.map { it.value }.toTypedArray())
            .build()

        internal fun isCurrent(settings: RubbishSettings, streetId: Long, pickupDay: Long, today: LocalDate): Boolean =
            settings.remindersEnabled && settings.activeStreet?.id == streetId &&
                pickupDay == today.plusDays(1).toEpochDay()

        fun hasPermission(context: Context): Boolean =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
                ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) ==
                PackageManager.PERMISSION_GRANTED

        fun canPostNotifications(context: Context): Boolean {
            val manager = NotificationManagerCompat.from(context)
            if (!hasPermission(context) || !manager.areNotificationsEnabled()) return false
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return true
            val channel = manager.getNotificationChannel(CHANNEL_ID) ?: return false
            return channel.importance != NotificationManager.IMPORTANCE_NONE
        }

        internal fun dismiss(context: Context) {
            NotificationManagerCompat.from(context).cancel(NOTIFICATION_ID)
        }

        const val TAG = "rubbish_schedule_notification"
        const val CHANNEL_ID = "rubbish-schedule"
        private const val NOTIFICATION_ID = 4_721
        private const val WORKER_DATA_RUBBISH_TYPES_KEY = "rubbishTypes"
        private const val STREET_ID = "streetId"
        private const val PICKUP_DAY = "pickupEpochDay"

    }

}
