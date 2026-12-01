package com.lambdadigamma.events.data.di

import com.lambdadigamma.core.extensions.resultOf
import com.lambdadigamma.events.data.EventRepository
import com.lambdadigamma.events.data.local.preferences.DefaultFavoriteEventsFilterRepository
import com.lambdadigamma.events.data.local.preferences.DefaultTimetableFilterRepository
import com.lambdadigamma.events.data.local.preferences.FavoriteEventsFilterRepository
import com.lambdadigamma.events.data.local.preferences.TimetableFilterRepository
import com.lambdadigamma.events.domain.RefreshEventsUseCase
import dagger.Binds
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.components.SingletonComponent
import javax.inject.Singleton

@Module
@InstallIn(SingletonComponent::class)
internal object EventModule {

    @Provides
    fun provideRefreshEventsUseCase(repository: EventRepository) =
        RefreshEventsUseCase { force -> resultOf { repository.refresh(force) } }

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
