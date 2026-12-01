package com.lambdadigamma.events.data.di

import com.lambdadigamma.core.extensions.resultOf
import com.lambdadigamma.events.data.EventRepository
import com.lambdadigamma.events.data.local.preferences.DefaultFavoriteEventsFilterRepository
import com.lambdadigamma.events.data.local.preferences.DefaultTimetableFilterRepository
import com.lambdadigamma.events.data.local.preferences.FavoriteEventsFilterRepository
import com.lambdadigamma.events.data.local.preferences.TimetableFilterRepository
import com.lambdadigamma.events.domain.GetFavoriteEventsUseCase
import com.lambdadigamma.events.domain.GetTimetableUseCase
import com.lambdadigamma.events.domain.RefreshEventsUseCase
import com.lambdadigamma.events.domain.SearchEventsUseCase
import com.lambdadigamma.events.presentation.mapper.toFavoriteEventsData
import com.lambdadigamma.events.presentation.mapper.toTimetableData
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
    fun provideGetTimetableUseCase(repository: EventRepository) =
        GetTimetableUseCase { repository.events().asResults { it.toTimetableData() } }

    @Provides
    fun provideGetFavoriteEventsUseCase(repository: EventRepository) =
        GetFavoriteEventsUseCase { repository.favoriteEvents().asResults { it.toFavoriteEventsData() } }

    @Provides
    fun provideSearchEventsUseCase(repository: EventRepository) =
        SearchEventsUseCase { query -> repository.searchEvents(query).asResults { it } }

    @Provides
    fun provideRefreshEventsUseCase(repository: EventRepository) =
        RefreshEventsUseCase { resultOf { repository.refresh() } }

    private fun <T, R> Flow<T>.asResults(transform: (T) -> R): Flow<Result<R>> =
        map { Result.success(transform(it)) }.catch { emit(Result.failure(it)) }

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
