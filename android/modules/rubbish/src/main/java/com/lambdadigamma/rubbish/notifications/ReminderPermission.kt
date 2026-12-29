package com.lambdadigamma.rubbish.notifications

import android.Manifest
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.platform.LocalContext
import androidx.core.app.NotificationManagerCompat
import androidx.lifecycle.compose.LifecycleResumeEffect

@Composable
fun rememberNotificationAccess(): Boolean {
    val context = LocalContext.current
    var allowed by remember(context) { mutableStateOf(RubbishScheduleNotificationWorker.canPostNotifications(context)) }
    LifecycleResumeEffect(context) {
        allowed = RubbishScheduleNotificationWorker.canPostNotifications(context)
        onPauseOrDispose { }
    }
    return allowed
}

fun Context.openReminderSettings() {
    val settings = when {
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O ->
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null))
        NotificationManagerCompat.from(this).areNotificationsEnabled() ->
            Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                .putExtra(Settings.EXTRA_CHANNEL_ID, RubbishScheduleNotificationWorker.CHANNEL_ID)
        else -> Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
    }
    startActivity(settings)
}

/** System and channel settings can still block reminders after the permission is granted. */
@Composable
fun rememberEnableReminders(onEnable: () -> Unit, onDenied: () -> Unit): () -> Unit {
    val context = LocalContext.current
    val currentOnEnable by rememberUpdatedState(onEnable)
    val currentOnDenied by rememberUpdatedState(onDenied)
    val launcher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (granted && RubbishScheduleNotificationWorker.canPostNotifications(context)) {
            currentOnEnable()
        } else currentOnDenied()
    }
    return {
        when {
            RubbishScheduleNotificationWorker.canPostNotifications(context) -> currentOnEnable()
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                !RubbishScheduleNotificationWorker.hasPermission(context) ->
                launcher.launch(Manifest.permission.POST_NOTIFICATIONS)
            else -> currentOnDenied()
        }
    }
}
