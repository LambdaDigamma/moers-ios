package com.lambdadigamma.moersfestival.setup

import android.content.Context
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.intPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import com.lambdadigamma.core.utils.dataStore
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import javax.inject.Inject
import javax.inject.Singleton

data class AppSetupState(
    val onboardingCompleted: Boolean = false,
    val downloadPromptHandled: Boolean = false,
    val notificationPermissionRequested: Boolean = false,
    val notificationTopicSubscribed: Boolean = false,
    val notificationTopicSyncVersion: Int = 0,
    val notificationLanguageTopic: String? = null,
)

@Singleton
class AppSetupRepository @Inject constructor(
    @param:ApplicationContext private val context: Context,
) {

    fun observeState(): Flow<AppSetupState> {
        return context.dataStore.data.map { preferences ->
            AppSetupState(
                onboardingCompleted = preferences[Keys.onboardingCompleted] ?: false,
                downloadPromptHandled = preferences[Keys.downloadPromptHandled] ?: false,
                notificationPermissionRequested = preferences[Keys.notificationPermissionRequested] ?: false,
                notificationTopicSubscribed = preferences[Keys.notificationTopicSubscribed] ?: false,
                notificationTopicSyncVersion = preferences[Keys.notificationTopicSyncVersion] ?: 0,
                notificationLanguageTopic = preferences[Keys.notificationLanguageTopic],
            )
        }
    }

    suspend fun setOnboardingCompleted(completed: Boolean = true) {
        context.dataStore.edit { preferences ->
            preferences[Keys.onboardingCompleted] = completed
        }
    }

    suspend fun setDownloadPromptHandled(handled: Boolean = true) {
        context.dataStore.edit { preferences ->
            preferences[Keys.downloadPromptHandled] = handled
        }
    }

    suspend fun setNotificationPermissionRequested(requested: Boolean = true) {
        context.dataStore.edit { preferences ->
            preferences[Keys.notificationPermissionRequested] = requested
        }
    }

    suspend fun setNotificationTopicsSynced(
        languageTopic: String,
        syncVersion: Int = NOTIFICATION_TOPIC_SYNC_VERSION,
    ) {
        context.dataStore.edit { preferences ->
            preferences[Keys.notificationTopicSubscribed] = true
            preferences[Keys.notificationTopicSyncVersion] = syncVersion
            preferences[Keys.notificationLanguageTopic] = languageTopic
        }
    }

    companion object {
        const val NOTIFICATION_TOPIC_SYNC_VERSION = 2
    }

    private object Keys {
        val onboardingCompleted = booleanPreferencesKey("festival_setup_onboarding_completed")
        val downloadPromptHandled = booleanPreferencesKey("festival_setup_download_prompt_handled")
        val notificationPermissionRequested = booleanPreferencesKey("festival_setup_notification_permission_requested")
        val notificationTopicSubscribed = booleanPreferencesKey("festival_setup_notification_topic_subscribed")
        val notificationTopicSyncVersion = intPreferencesKey("festival_setup_notification_topic_sync_version")
        val notificationLanguageTopic = stringPreferencesKey("festival_setup_notification_language_topic")
    }
}
