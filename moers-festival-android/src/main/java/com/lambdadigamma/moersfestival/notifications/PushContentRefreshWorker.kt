package com.lambdadigamma.moersfestival.notifications

import android.app.NotificationManager
import android.content.Context
import androidx.core.app.NotificationCompat
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.ForegroundInfo
import androidx.work.ListenableWorker
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequest
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.OutOfQuotaPolicy
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import androidx.work.workDataOf
import com.lambdadigamma.events.domain.RefreshEventsUseCase
import com.lambdadigamma.map.domain.usecase.RefreshFestivalMapUseCase
import com.lambdadigamma.moers.utils.notifications.NotificationHelper
import com.lambdadigamma.moersfestival.R
import dagger.hilt.EntryPoint
import dagger.hilt.InstallIn
import dagger.hilt.android.EntryPointAccessors
import dagger.hilt.android.qualifiers.ApplicationContext
import dagger.hilt.components.SingletonComponent
import timber.log.Timber
import javax.inject.Inject

/**
 * Hands the refresh to WorkManager: FCM only keeps the process alive while onMessageReceived
 * runs, so a coroutine started there can die with a cached process. A newer push replaces a
 * refresh of the same content that is still waiting or running, so the latest data is loaded.
 */
class WorkManagerPushRefreshScheduler(
    private val workManager: () -> WorkManager,
) : PushRefreshScheduler {

    @Inject
    constructor(@ApplicationContext context: Context) : this({ WorkManager.getInstance(context) })

    override fun schedule(content: PushRefreshContent) {
        workManager().enqueueUniqueWork(content.uniqueWorkName, ExistingWorkPolicy.REPLACE, pushRefreshRequest(content))
    }
}

internal val PushRefreshContent.uniqueWorkName: String
    get() = "push-refresh-$key"

/** Expedited while the quota lasts, and only once the device is online. */
internal fun pushRefreshRequest(content: PushRefreshContent): OneTimeWorkRequest =
    OneTimeWorkRequestBuilder<PushContentRefreshWorker>()
        .setExpedited(OutOfQuotaPolicy.RUN_AS_NON_EXPEDITED_WORK_REQUEST)
        .setConstraints(Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build())
        .setInputData(workDataOf(PushContentRefreshWorker.KEY_CONTENT to content.key))
        .build()

/** The forced refresh a push asks for, retried a few times when it fails. */
class PushContentRefresh @Inject constructor(
    private val refreshEventsUseCase: RefreshEventsUseCase,
    private val refreshFestivalMapUseCase: RefreshFestivalMapUseCase,
) {

    suspend operator fun invoke(content: PushRefreshContent, runAttemptCount: Int): ListenableWorker.Result {
        val result = when (content) {
            PushRefreshContent.Events -> refreshEventsUseCase(true)
            PushRefreshContent.Maps -> refreshFestivalMapUseCase(true)
        }

        return result.fold(
            onSuccess = { ListenableWorker.Result.success() },
            onFailure = { throwable ->
                Timber.w(throwable, "Failed to refresh %s after push notification.", content.key)
                if (runAttemptCount + 1 < MAX_ATTEMPTS) {
                    ListenableWorker.Result.retry()
                } else {
                    ListenableWorker.Result.failure()
                }
            },
        )
    }

    companion object {
        const val MAX_ATTEMPTS = 3
    }
}

/** Runs [PushContentRefresh] for the content in its input data. */
class PushContentRefreshWorker(
    context: Context,
    parameters: WorkerParameters,
) : CoroutineWorker(context, parameters) {

    @EntryPoint
    @InstallIn(SingletonComponent::class)
    interface Dependencies {
        fun pushContentRefresh(): PushContentRefresh
    }

    override suspend fun doWork(): Result {
        val content = PushRefreshContent.fromKey(inputData.getString(KEY_CONTENT)) ?: return Result.failure()
        val refresh = EntryPointAccessors.fromApplication(applicationContext, Dependencies::class.java)
            .pushContentRefresh()

        return refresh(content, runAttemptCount)
    }

    /** Below Android 12, expedited work runs as a foreground service and needs a notification. */
    override suspend fun getForegroundInfo(): ForegroundInfo {
        val channelId = applicationContext.getString(R.string.content_refresh_notification_channel_id)
        NotificationHelper.createNotificationChannel(
            channelId = channelId,
            context = applicationContext,
            importance = NotificationManager.IMPORTANCE_LOW,
            showBadge = false,
            name = applicationContext.getString(R.string.content_refresh_notification_channel_name),
            description = applicationContext.getString(R.string.content_refresh_notification_channel_description),
        )

        val notification = NotificationCompat.Builder(applicationContext, channelId)
            .setSmallIcon(R.drawable.ic_stat_ic_notification)
            .setContentTitle(applicationContext.getString(R.string.content_refresh_notification_title))
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setSilent(true)
            .setOngoing(true)
            .build()

        return ForegroundInfo(FOREGROUND_NOTIFICATION_ID, notification)
    }

    companion object {
        const val KEY_CONTENT = "refresh_content"
        private const val FOREGROUND_NOTIFICATION_ID = 0x5245
    }
}
