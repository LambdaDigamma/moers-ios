package com.lambdadigamma.news.data

import com.lambdadigamma.festival.api.FestivalApi
import com.lambdadigamma.festival.api.FestivalJson
import com.lambdadigamma.festival.api.generated.apis.NewsApi
import com.lambdadigamma.festival.api.generated.apis.PagesApi
import com.lambdadigamma.festival.api.generated.models.FestivalV2NewsFeed200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2NewsShow200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2ScreensNews200Response
import okhttp3.ResponseBody.Companion.toResponseBody
import retrofit2.Response

/** Answers with the recorded API responses in the fixtures. */
class FakeNewsApi(
    private val failure: Exception? = null,
    private val articleErrorCode: Int = 404,
    /** Answer for the news tab's page instead of the fixture, such as 404 while none is shown. */
    private val screenErrorCode: Int? = null,
) : NewsApi, PagesApi {

    var screenRequests = 0
        private set

    /** This fake in both cache modes, as the news API. */
    fun both(): FestivalApi<NewsApi> = FestivalApi(cached = this, revalidating = this)

    /** This fake in both cache modes, as the pages API. */
    fun pages(): FestivalApi<PagesApi> = FestivalApi(cached = this, revalidating = this)

    override suspend fun festivalV2NewsFeed(
        moersVersion: NewsApi.MoersVersionFestivalV2NewsFeed?,
        acceptLanguage: String?,
        ifNoneMatch: String?,
    ): Response<FestivalV2NewsFeed200Response> = error("The app reads the news tab's page, not the feed.")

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

    override suspend fun festivalV2ScreensNews(
        moersVersion: PagesApi.MoersVersionFestivalV2ScreensNews?,
        acceptLanguage: String?,
        ifNoneMatch: String?,
    ): Response<FestivalV2ScreensNews200Response> {
        screenRequests += 1
        failure?.let { throw it }
        screenErrorCode?.let { code ->
            return Response.error(code, """{"message":"Error"}""".toResponseBody())
        }
        return Response.success(fixture("news-screen"))
    }

    override suspend fun festivalV2PagesShow(
        page: String,
        moersVersion: PagesApi.MoersVersionFestivalV2PagesShow?,
        acceptLanguage: String?,
        ifNoneMatch: String?,
    ): Response<FestivalV2ScreensNews200Response> {
        failure?.let { throw it }
        if (page != ARRIVAL_PAGE_ID) {
            return Response.error(404, """{"message":"Error"}""".toResponseBody())
        }
        return Response.success(fixture("page"))
    }

    companion object {
        /** The page the banner of the news-screen fixture leads to (the page fixture). */
        const val ARRIVAL_PAGE_ID = "01a24c06-f161-701c-be69-4c919f287973"

        inline fun <reified T> fixture(name: String): T {
            val text = requireNotNull(FakeNewsApi::class.java.getResource("/fixtures/$name.json")).readText()
            return FestivalJson.decodeFromString<T>(text)
        }
    }
}
