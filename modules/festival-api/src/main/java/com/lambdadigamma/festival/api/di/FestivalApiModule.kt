package com.lambdadigamma.festival.api.di

import android.content.Context
import com.jakewharton.retrofit2.converter.kotlinx.serialization.asConverterFactory
import com.lambdadigamma.festival.api.FestivalHeadersInterceptor
import com.lambdadigamma.festival.api.FestivalJson
import com.lambdadigamma.festival.api.generated.apis.AppApi
import com.lambdadigamma.festival.api.generated.apis.EventsApi
import com.lambdadigamma.festival.api.generated.apis.MapApi
import com.lambdadigamma.festival.api.generated.apis.NewsApi
import com.lambdadigamma.festival.api.generated.apis.StreamApi
import com.lambdadigamma.festival.api.generated.apis.VenuesApi
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.android.qualifiers.ApplicationContext
import dagger.hilt.components.SingletonComponent
import kotlinx.serialization.json.Json
import okhttp3.Cache
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import retrofit2.Retrofit
import retrofit2.create
import java.io.File
import javax.inject.Singleton

/** The one HTTP stack of the festival app: one [OkHttpClient] with one [Cache], one [Retrofit]. */
@Module
@InstallIn(SingletonComponent::class)
object FestivalApiModule {

    const val BASE_URL = "https://moers.app/api/"
    private const val CACHE_DIRECTORY = "festival_api"
    private const val CACHE_SIZE_BYTES = 50L * 1024L * 1024L

    @Provides
    fun provideJson(): Json = FestivalJson

    @Provides
    @Singleton
    fun provideOkHttpClient(@ApplicationContext context: Context): OkHttpClient =
        OkHttpClient.Builder()
            .cache(Cache(File(context.cacheDir, CACHE_DIRECTORY), CACHE_SIZE_BYTES))
            .addInterceptor(FestivalHeadersInterceptor())
            .build()

    @Provides
    @Singleton
    fun provideRetrofit(client: OkHttpClient, json: Json): Retrofit =
        Retrofit.Builder()
            .baseUrl(BASE_URL)
            .client(client)
            .addConverterFactory(json.asConverterFactory("application/json".toMediaType()))
            .build()

    @Provides
    @Singleton
    fun provideAppApi(retrofit: Retrofit): AppApi = retrofit.create()

    @Provides
    @Singleton
    fun provideEventsApi(retrofit: Retrofit): EventsApi = retrofit.create()

    @Provides
    @Singleton
    fun provideMapApi(retrofit: Retrofit): MapApi = retrofit.create()

    @Provides
    @Singleton
    fun provideNewsApi(retrofit: Retrofit): NewsApi = retrofit.create()

    @Provides
    @Singleton
    fun provideStreamApi(retrofit: Retrofit): StreamApi = retrofit.create()

    @Provides
    @Singleton
    fun provideVenuesApi(retrofit: Retrofit): VenuesApi = retrofit.create()
}
