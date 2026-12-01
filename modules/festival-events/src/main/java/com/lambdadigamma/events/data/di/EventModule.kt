package com.lambdadigamma.events.data.di

import com.lambdadigamma.core.extensions.resultOf
import com.lambdadigamma.events.data.EventRepository
import com.lambdadigamma.events.data.local.preferences.DefaultFavoriteEventsFilterRepository
import com.lambdadigamma.events.data.local.preferences.DefaultTimetableFilterRepository
import com.lambdadigamma.events.data.local.preferences.FavoriteEventsFilterRepository
import com.lambdadigamma.events.data.local.preferences.TimetableFilterRepository
import com.lambdadigamma.events.domain.RefreshEventsUseCase
import com.lambdadigamma.events.domain.SearchEventsUseCase
import dagger.Binds
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.components.SingletonComponent
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.map
import javax.inject.Singleton

@Module
@InstallIn(SingletonComponent::class)
internal object EventModule {

    @Provides
    fun provideSearchEventsUseCase(repository: EventRepository) =
        SearchEventsUseCase { query -> repository.searchEvents(query).asResults() }

    @Provides
    fun provideRefreshEventsUseCase(repository: EventRepository) =
        RefreshEventsUseCase { resultOf { repository.refresh() } }

    private fun <T> Flow<T>.asResults(): Flow<Result<T>> =
        map { Result.success(it) }.catch { emit(Result.failure(it)) }

    @Module
    @InstallIn(SingletonComponent::class)
    interface BindsModule {

        @Binds
        @Singleton
        fun bindFavoriteEventsFilterRepository(
            impl: DefaultFavoriteEventsFilterRepository,
        ): FavoriteEventsFilterRepository

        @Binds
        @Singleton
        fun bindTimetableFilterRepository(
            impl: DefaultTimetableFilterRepository,
        ): TimetableFilterRepository
    }
}
