package com.lambdadigamma.moersfestival.setup

import com.lambdadigamma.moersfestival.notifications.FestivalNotificationLanguage
import com.lambdadigamma.moersfestival.notifications.FestivalNotificationLanguageProvider
import com.lambdadigamma.moersfestival.notifications.FestivalNotificationManager
import io.mockk.coEvery
import io.mockk.coVerify
import io.mockk.every
import io.mockk.mockk
import io.mockk.verify
import java.io.IOException
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.jupiter.api.AfterEach
import org.junit.jupiter.api.BeforeEach
import org.junit.jupiter.api.Test
import kotlin.test.assertFalse
import kotlin.test.assertTrue

@OptIn(ExperimentalCoroutinesApi::class)
class AppSetupViewModelTest {

    private val dispatcher = StandardTestDispatcher()

    private lateinit var repository: AppSetupRepository
    private lateinit var notificationManager: FestivalNotificationManager
    private lateinit var notificationLanguageProvider: FestivalNotificationLanguageProvider
    private lateinit var stateFlow: MutableStateFlow<AppSetupState>

    private var permissionGranted = false
    private var currentLanguage = FestivalNotificationLanguage.English

    @BeforeEach
    fun setUp() {
        Dispatchers.setMain(dispatcher)

        stateFlow = MutableStateFlow(AppSetupState())
        repository = mockk(relaxed = true)
        notificationManager = mockk(relaxed = true)
        notificationLanguageProvider = mockk(relaxed = true)

        every { repository.observeState() } returns stateFlow
        every { notificationManager.hasNotificationPermission() } answers { permissionGranted }
        every { notificationManager.ensureDefaultNotificationChannel() } returns Unit
        every { notificationManager.openSystemNotificationSettings() } returns Unit
        every { notificationLanguageProvider.currentLanguage() } answers { currentLanguage }
        coEvery {
            notificationManager.syncNotificationTopics(any(), any())
        } returns Result.success(Unit)
        coEvery { repository.setOnboardingCompleted(any()) } answers {
            stateFlow.value = stateFlow.value.copy(onboardingCompleted = firstArg())
            Unit
        }
        coEvery { repository.setDownloadPromptHandled(any()) } answers {
            stateFlow.value = stateFlow.value.copy(downloadPromptHandled = firstArg())
            Unit
        }
        coEvery { repository.setNotificationPermissionRequested(any()) } answers {
            stateFlow.value = stateFlow.value.copy(notificationPermissionRequested = firstArg())
            Unit
        }
        coEvery { repository.setNotificationTopicsSynced(any(), any()) } answers {
            stateFlow.value = stateFlow.value.copy(
                notificationTopicSubscribed = true,
                notificationTopicSyncVersion = secondArg(),
                notificationLanguageTopic = firstArg(),
            )
            Unit
        }
    }

    @AfterEach
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `should transition from onboarding to download prompt`() = runTest(dispatcher) {
        permissionGranted = false
        val objectUnderTest = AppSetupViewModel(repository, notificationManager, notificationLanguageProvider)
        advanceUntilIdle()

        assertTrue(objectUnderTest.uiState.value.shouldShowOnboarding)
        assertFalse(objectUnderTest.uiState.value.shouldShowDownloadPrompt)

        objectUnderTest.completeOnboarding()
        advanceUntilIdle()

        assertFalse(objectUnderTest.uiState.value.shouldShowOnboarding)
        assertTrue(objectUnderTest.uiState.value.shouldShowDownloadPrompt)

        objectUnderTest.markDownloadPromptHandled()
        advanceUntilIdle()

        assertFalse(objectUnderTest.uiState.value.shouldShowDownloadPrompt)
        verify(exactly = 1) { notificationManager.ensureDefaultNotificationChannel() }
        coVerify(exactly = 0) { notificationManager.syncNotificationTopics(any(), any()) }
    }

    @Test
    fun `should sync notification topics when permission is already granted`() = runTest(dispatcher) {
        permissionGranted = true
        val objectUnderTest = AppSetupViewModel(repository, notificationManager, notificationLanguageProvider)
        advanceUntilIdle()

        assertTrue(objectUnderTest.uiState.value.notificationPermissionGranted)
        assertTrue(objectUnderTest.uiState.value.notificationTopicSubscribed)
        assertFalse(objectUnderTest.uiState.value.isSyncingNotifications)

        coVerify(exactly = 1) {
            notificationManager.syncNotificationTopics(FestivalNotificationLanguage.English, null)
        }
    }

    @Test
    fun `should sync notification topics after notification permission becomes available`() = runTest(dispatcher) {
        permissionGranted = false
        val objectUnderTest = AppSetupViewModel(repository, notificationManager, notificationLanguageProvider)
        advanceUntilIdle()

        coVerify(exactly = 0) { notificationManager.syncNotificationTopics(any(), any()) }

        permissionGranted = true
        objectUnderTest.refreshNotificationState()
        advanceUntilIdle()

        assertTrue(objectUnderTest.uiState.value.notificationPermissionGranted)
        assertTrue(objectUnderTest.uiState.value.notificationTopicSubscribed)
        assertFalse(objectUnderTest.uiState.value.isSyncingNotifications)
        coVerify(exactly = 1) {
            notificationManager.syncNotificationTopics(FestivalNotificationLanguage.English, null)
        }
    }

    @Test
    fun `should migrate legacy notification topic subscription state`() = runTest(dispatcher) {
        permissionGranted = true
        currentLanguage = FestivalNotificationLanguage.German
        stateFlow.value = AppSetupState(notificationTopicSubscribed = true)

        val objectUnderTest = AppSetupViewModel(repository, notificationManager, notificationLanguageProvider)
        advanceUntilIdle()

        assertTrue(objectUnderTest.uiState.value.notificationTopicSubscribed)
        coVerify(exactly = 1) {
            notificationManager.syncNotificationTopics(FestivalNotificationLanguage.German, null)
        }
    }

    @Test
    fun `should resync when notification language changes`() = runTest(dispatcher) {
        permissionGranted = true
        stateFlow.value = AppSetupState(
            notificationTopicSubscribed = true,
            notificationTopicSyncVersion = AppSetupRepository.NOTIFICATION_TOPIC_SYNC_VERSION,
            notificationLanguageTopic = FestivalNotificationLanguage.English.topic,
        )

        val objectUnderTest = AppSetupViewModel(repository, notificationManager, notificationLanguageProvider)
        advanceUntilIdle()

        coVerify(exactly = 0) { notificationManager.syncNotificationTopics(any(), any()) }

        currentLanguage = FestivalNotificationLanguage.German
        objectUnderTest.refreshNotificationState()
        advanceUntilIdle()

        assertTrue(objectUnderTest.uiState.value.notificationTopicSubscribed)
        coVerify(exactly = 1) {
            notificationManager.syncNotificationTopics(
                FestivalNotificationLanguage.German,
                FestivalNotificationLanguage.English.topic,
            )
        }
    }

    @Test
    fun `should not persist topic sync state when sync fails`() = runTest(dispatcher) {
        permissionGranted = true
        coEvery {
            notificationManager.syncNotificationTopics(any(), any())
        } returns Result.failure(IOException("FIS_AUTH_ERROR"))

        val objectUnderTest = AppSetupViewModel(repository, notificationManager, notificationLanguageProvider)
        advanceUntilIdle()

        assertFalse(objectUnderTest.uiState.value.notificationTopicSubscribed)
        assertFalse(objectUnderTest.uiState.value.isSyncingNotifications)
        coVerify(exactly = 0) { repository.setNotificationTopicsSynced(any(), any()) }
    }

    @Test
    fun `should continue onboarding while notification topic sync is pending`() = runTest(dispatcher) {
        val topicSubscription = CompletableDeferred<Result<Unit>>()
        permissionGranted = true
        coEvery { notificationManager.syncNotificationTopics(any(), any()) } coAnswers {
            topicSubscription.await()
        }

        val objectUnderTest = AppSetupViewModel(repository, notificationManager, notificationLanguageProvider)
        advanceUntilIdle()

        assertTrue(objectUnderTest.uiState.value.shouldShowOnboarding)
        assertTrue(objectUnderTest.uiState.value.isSyncingNotifications)

        objectUnderTest.completeOnboarding()
        advanceUntilIdle()

        assertFalse(objectUnderTest.uiState.value.shouldShowOnboarding)
        assertTrue(objectUnderTest.uiState.value.shouldShowDownloadPrompt)

        topicSubscription.complete(Result.failure(IOException("FIS_AUTH_ERROR")))
        advanceUntilIdle()

        assertFalse(objectUnderTest.uiState.value.isSyncingNotifications)
    }

}
