package com.lambdadigamma.news.data

import com.lambdadigamma.festival.api.FestivalApi
import com.lambdadigamma.festival.api.FestivalJson
import com.lambdadigamma.festival.api.generated.apis.NewsApi
import com.lambdadigamma.festival.api.generated.models.FestivalV2NewsFeed200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2NewsShow200Response
import okhttp3.ResponseBody.Companion.toResponseBody
import retrofit2.Response

/** Answers with the recorded API responses in the fixtures. */
class FakeNewsApi(
    private val failure: Exception? = null,
    private val articleErrorCode: Int = 404,
) : NewsApi {

    var feedRequests = 0
        private set

    /** This fake in both cache modes. */
    fun both(): FestivalApi<NewsApi> = FestivalApi(cached = this, revalidating = this)

    override suspend fun festivalV2NewsFeed(
        moersVersion: NewsApi.MoersVersionFestivalV2NewsFeed?,
        acceptLanguage: String?,
        ifNoneMatch: String?,
    ): Response<FestivalV2NewsFeed200Response> {
        feedRequests += 1
        failure?.let { throw it }
        return Response.success(fixture("news-feed"))
    }

    override suspend fun festivalV2NewsShow(
        post: Int,
        moersVersion: NewsApi.MoersVersionFestivalV2NewsShow?,
        acceptLanguage: String?,
        ifNoneMatch: String?,
    ): Response<FestivalV2NewsShow200Response> {
        failure?.let { throw it }
        if (post != 78) {
            return Response.error(articleErrorCode, """{"message":"Error"}""".toResponseBody())
        }
        return Response.success(fixture("news-article"))
    }

    companion object {
        inline fun <reified T> fixture(name: String): T {
            val text = requireNotNull(FakeNewsApi::class.java.getResource("/fixtures/$name.json")).readText()
            return FestivalJson.decodeFromString<T>(text)
        }
    }
}
