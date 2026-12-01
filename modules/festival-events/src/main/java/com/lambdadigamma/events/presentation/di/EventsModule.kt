package com.lambdadigamma.events.presentation.di

import dagger.Binds
import dagger.Module
import dagger.hilt.InstallIn
import dagger.hilt.components.SingletonComponent
import dagger.multibindings.IntoSet
import com.lambdadigamma.core.navigation.NavigationFactory
import com.lambdadigamma.events.presentation.EventsNavigationFactory
import com.lambdadigamma.events.presentation.detail.EventDetailUiState
import com.lambdadigamma.events.presentation.download.DownloadEventsUiState
import com.lambdadigamma.events.presentation.favorites.FavoriteEventsUiState
import com.lambdadigamma.events.presentation.search.EventSearchUiState
import com.lambdadigamma.events.presentation.timetable.TimetableUiState
import com.lambdadigamma.events.data.EventRepository
import com.lambdadigamma.events.presentation.favorites.GetFavoriteEventsUseCase
import com.lambdadigamma.events.presentation.mapper.toFavoriteEventsData
import com.lambdadigamma.events.presentation.mapper.toTimetableData
import com.lambdadigamma.events.presentation.timetable.GetTimetableUseCase
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.map
import dagger.Provides
import dagger.hilt.android.components.ViewModelComponent
import javax.inject.Singleton

@Module
@InstallIn(ViewModelComponent::class)
internal object EventsViewModelModule {

    @Provides
    fun provideGetTimetableUseCase(repository: EventRepository) = GetTimetableUseCase {
        repository.events()
            .map { Result.success(it.toTimetableData()) }
            .catch { emit(Result.failure(it)) }
    }

    @Provides
    fun provideGetFavoriteEventsUseCase(repository: EventRepository) = GetFavoriteEventsUseCase {
        repository.favoriteEvents()
            .map { Result.success(it.toFavoriteEventsData()) }
            .catch { emit(Result.failure(it)) }
    }

    @Provides
    fun provideInitialTimetableUiState(): TimetableUiState = TimetableUiState(isLoading = true)

    @Provides
    fun provideInitialFavoriteEventsUiState(): FavoriteEventsUiState = FavoriteEventsUiState(isLoading = true)

    @Provides
    fun provideInitialEventDetailUiState(): EventDetailUiState = EventDetailUiState(isLoading = true)

    @Provides
    fun provideInitialEventDownloadUiState(): DownloadEventsUiState = DownloadEventsUiState(isLoading = true)

    @Provides
    fun provideInitialEventSearchUiState(): EventSearchUiState = EventSearchUiState(isLoading = true)
}

@Module
@InstallIn(SingletonComponent::class)
internal interface EventsSingletonModule {

    @Singleton
    @Binds
    @IntoSet
    fun bindEventsNavigationFactory(factory: EventsNavigationFactory): NavigationFactory
}
