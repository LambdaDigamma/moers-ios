package com.lambdadigamma.festival.api.di

import android.content.Context
import com.jakewharton.retrofit2.converter.kotlinx.serialization.asConverterFactory
import com.lambdadigamma.festival.api.BuildConfig
import com.lambdadigamma.festival.api.FestivalApi
import com.lambdadigamma.festival.api.FestivalHeadersInterceptor
import com.lambdadigamma.festival.api.FestivalJson
import com.lambdadigamma.festival.api.RevalidateInterceptor
import com.lambdadigamma.festival.api.generated.apis.EventsApi
import com.lambdadigamma.festival.api.generated.apis.MapApi
import com.lambdadigamma.festival.api.generated.apis.NewsApi
import com.lambdadigamma.festival.api.generated.apis.PagesApi
import com.lambdadigamma.festival.api.generated.apis.VenuesApi
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.android.qualifiers.ApplicationContext
import dagger.hilt.components.SingletonComponent
import okhttp3.Cache
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.logging.HttpLoggingInterceptor
import retrofit2.Retrofit
import retrofit2.create
import java.io.File
import javax.inject.Singleton

/**
 * The one HTTP stack of the festival app: one [OkHttpClient] with one [Cache], and Retrofit on
 * top of it. The revalidating variant is the same client (same cache and connections) with
 * [RevalidateInterceptor] added, see [FestivalApi].
 *
 * Only the APIs the app reads are bound; app-config and stream have no Android screen yet.
 */
@Module
@InstallIn(SingletonComponent::class)
object FestivalApiModule {

    /** Production unless the build was pointed at another server, see `festivalApiBaseUrl`. */
    const val BASE_URL = BuildConfig.BASE_URL
    private const val CACHE_DIRECTORY = "festival_api"
    private const val CACHE_SIZE_BYTES = 50L * 1024L * 1024L

    @Provides
    @Singleton
    fun provideHttpClient(@ApplicationContext context: Context): FestivalApi<OkHttpClient> {
        val client = OkHttpClient.Builder()
            .cache(Cache(File(context.cacheDir, CACHE_DIRECTORY), CACHE_SIZE_BYTES))
            .addInterceptor(FestivalHeadersInterceptor())
            .apply {
                if (BuildConfig.DEBUG) {
                    addNetworkInterceptor(HttpLoggingInterceptor().setLevel(HttpLoggingInterceptor.Level.BASIC))
                }
            }
            .build()
        return FestivalApi(
            cached = client,
            revalidating = client.newBuilder().addInterceptor(RevalidateInterceptor()).build(),
        )
    }

    @Provides
    @Singleton
    fun provideRetrofit(clients: FestivalApi<OkHttpClient>): FestivalApi<Retrofit> = FestivalApi(
        cached = retrofit(clients.cached),
        revalidating = retrofit(clients.revalidating),
    )

    @Provides
    @Singleton
    fun provideEventsApi(retrofit: FestivalApi<Retrofit>): FestivalApi<EventsApi> = retrofit.create()

    @Provides
    @Singleton
    fun provideMapApi(retrofit: FestivalApi<Retrofit>): FestivalApi<MapApi> = retrofit.create()

    @Provides
    @Singleton
    fun provideNewsApi(retrofit: FestivalApi<Retrofit>): FestivalApi<NewsApi> = retrofit.create()

    @Provides
    @Singleton
    fun providePagesApi(retrofit: FestivalApi<Retrofit>): FestivalApi<PagesApi> = retrofit.create()

    @Provides
    @Singleton
    fun provideVenuesApi(retrofit: FestivalApi<Retrofit>): FestivalApi<VenuesApi> = retrofit.create()

    private fun retrofit(client: OkHttpClient): Retrofit = Retrofit.Builder()
        .baseUrl(BASE_URL)
        .client(client)
        .addConverterFactory(FestivalJson.asConverterFactory("application/json".toMediaType()))
        .build()

    private inline fun <reified T : Any> FestivalApi<Retrofit>.create(): FestivalApi<T> =
        FestivalApi(cached = cached.create<T>(), revalidating = revalidating.create<T>())
}
