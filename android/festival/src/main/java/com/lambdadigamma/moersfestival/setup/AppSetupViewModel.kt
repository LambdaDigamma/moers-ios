package com.lambdadigamma.moersfestival.setup

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.lambdadigamma.moersfestival.notifications.FestivalNotificationLanguage
import com.lambdadigamma.moersfestival.notifications.FestivalNotificationLanguageProvider
import com.lambdadigamma.moersfestival.notifications.FestivalNotificationManager
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import com.lambdadigamma.core.extensions.resultOf
import timber.log.Timber
import javax.inject.Inject

data class AppSetupUiState(
    val isLoading: Boolean = true,
    val onboardingCompleted: Boolean = false,
    val downloadPromptHandled: Boolean = false,
    val notificationPermissionGranted: Boolean = false,
    val notificationPermissionRequested: Boolean = false,
    val notificationTopicSubscribed: Boolean = false,
    val isSyncingNotifications: Boolean = false,
) {
    val shouldShowOnboarding: Boolean
        get() = !isLoading && !onboardingCompleted

    val shouldShowDownloadPrompt: Boolean
        get() = !isLoading && onboardingCompleted && !downloadPromptHandled
}

@HiltViewModel
class AppSetupViewModel @Inject constructor(
    private val repository: AppSetupRepository,
    private val notificationManager: FestivalNotificationManager,
    private val notificationLanguageProvider: FestivalNotificationLanguageProvider,
) : ViewModel() {

    private var storedState = AppSetupState()
    private var notificationSyncJob: Job? = null

    private val _uiState = MutableStateFlow(
        AppSetupUiState(
            notificationPermissionGranted = notificationManager.hasNotificationPermission(),
        )
    )
    val uiState: StateFlow<AppSetupUiState> = _uiState.asStateFlow()

    init {
        notificationManager.ensureDefaultNotificationChannel()

        viewModelScope.launch {
            repository.observeState().collect { state ->
                storedState = state
                val currentLanguage = notificationLanguageProvider.currentLanguage()
                _uiState.update {
                    it.copy(
                        isLoading = false,
                        onboardingCompleted = state.onboardingCompleted,
                        downloadPromptHandled = state.downloadPromptHandled,
                        notificationPermissionGranted = notificationManager.hasNotificationPermission(),
                        notificationPermissionRequested = state.notificationPermissionRequested,
                        notificationTopicSubscribed = state.hasSyncedNotificationTopics(currentLanguage),
                    )
                }

                startNotificationTopicSyncIfNeeded()
            }
        }
    }

    fun completeOnboarding() {
        viewModelScope.launch {
            repository.setOnboardingCompleted()
        }
    }

    fun markDownloadPromptHandled() {
        viewModelScope.launch {
            repository.setDownloadPromptHandled()
        }
    }

    fun markNotificationPermissionRequested() {
        viewModelScope.launch {
            repository.setNotificationPermissionRequested()
        }
    }

    fun refreshNotificationState() {
        viewModelScope.launch {
            _uiState.update {
                it.copy(
                    notificationPermissionGranted = notificationManager.hasNotificationPermission(),
                )
            }

            startNotificationTopicSyncIfNeeded()
        }
    }

    fun openSystemNotificationSettings() {
        notificationManager.openSystemNotificationSettings()
    }

    private fun startNotificationTopicSyncIfNeeded() {
        val permissionGranted = notificationManager.hasNotificationPermission()
        val currentLanguage = notificationLanguageProvider.currentLanguage()
        val notificationTopicsSynced = storedState.hasSyncedNotificationTopics(currentLanguage)

        _uiState.update {
            it.copy(
                notificationPermissionGranted = permissionGranted,
                notificationTopicSubscribed = notificationTopicsSynced,
            )
        }

        if (!permissionGranted ||
            notificationTopicsSynced ||
            notificationSyncJob?.isActive == true
        ) {
            return
        }

        notificationSyncJob = viewModelScope.launch {
            syncNotificationTopic(
                currentLanguage = currentLanguage,
                previousLanguageTopic = storedState.notificationLanguageTopic,
            )
        }
    }

    private suspend fun syncNotificationTopic(
        currentLanguage: FestivalNotificationLanguage,
        previousLanguageTopic: String?,
    ) {
        _uiState.update { it.copy(isSyncingNotifications = true) }

        try {
            resultOf {
                notificationManager.syncNotificationTopics(
                    language = currentLanguage,
                    previousLanguageTopic = previousLanguageTopic,
                )
            }
                .getOrElse { throwable -> Result.failure(throwable) }
                .onSuccess {
                    repository.setNotificationTopicsSynced(languageTopic = currentLanguage.topic)
                }
                .onFailure { throwable ->
                    Timber.w(throwable, "Failed to subscribe to festival notification topic.")
                }
        } finally {
            _uiState.update {
                it.copy(
                    isSyncingNotifications = false,
                    notificationPermissionGranted = notificationManager.hasNotificationPermission(),
                    notificationTopicSubscribed = storedState.hasSyncedNotificationTopics(
                        notificationLanguageProvider.currentLanguage(),
                    ),
                )
            }

            notificationSyncJob = null
        }
    }

    private fun AppSetupState.hasSyncedNotificationTopics(
        currentLanguage: FestivalNotificationLanguage,
    ): Boolean {
        return notificationTopicSubscribed &&
            notificationTopicSyncVersion >= AppSetupRepository.NOTIFICATION_TOPIC_SYNC_VERSION &&
            notificationLanguageTopic == currentLanguage.topic
    }
}
