package com.lambdadigamma.news.presentation.di

import com.lambdadigamma.core.navigation.NavigationFactory
import com.lambdadigamma.news.presentation.NewsNavigationFactory
import dagger.Binds
import dagger.Module
import dagger.hilt.InstallIn
import dagger.hilt.components.SingletonComponent
import dagger.multibindings.IntoSet
import javax.inject.Singleton

@Module
@InstallIn(SingletonComponent::class)
internal interface NewsSingletonModule {

    @Singleton
    @Binds
    @IntoSet
    fun bindNewsNavigationFactory(factory: NewsNavigationFactory): NavigationFactory
}
