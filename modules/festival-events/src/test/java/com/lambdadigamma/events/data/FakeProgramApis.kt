package com.lambdadigamma.events.data

import com.lambdadigamma.festival.api.FestivalApi
import com.lambdadigamma.festival.api.FestivalJson
import com.lambdadigamma.festival.api.generated.apis.EventsApi
import com.lambdadigamma.festival.api.generated.apis.VenuesApi
import com.lambdadigamma.festival.api.generated.models.FestivalV2EventsIndex200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2EventsShow200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2VenuesIndex200Response
import com.lambdadigamma.festival.api.generated.models.FestivalV2VenuesShow200Response
import retrofit2.Response

/** The same fake in both cache modes. */
fun <T : Any> T.both() = FestivalApi(cached = this, revalidating = this)

inline fun <reified T> fixture(name: String): T {
    val text = requireNotNull(FakeEventsApi::class.java.getResource("/fixtures/$name.json")).readText()
    return FestivalJson.decodeFromString<T>(text)
}

/** Answers with the recorded responses in the fixtures. */
class FakeEventsApi(private val failure: Exception? = null) : EventsApi {

    var indexRequests = 0
        private set

    override suspend fun festivalV2EventsIndex(
        moersVersion: EventsApi.MoersVersionFestivalV2EventsIndex?,
        acceptLanguage: String?,
        ifNoneMatch: String?,
    ): Response<FestivalV2EventsIndex200Response> {
        indexRequests += 1
        failure?.let { throw it }
        return Response.success(fixture("events"))
    }

    override suspend fun festivalV2EventsShow(
        event: Int,
        moersVersion: EventsApi.MoersVersionFestivalV2EventsShow?,
        acceptLanguage: String?,
        ifNoneMatch: String?,
    ): Response<FestivalV2EventsShow200Response> = Response.success(fixture("event"))
}

class FakeVenuesApi : VenuesApi {

    override suspend fun festivalV2VenuesIndex(
        moersVersion: VenuesApi.MoersVersionFestivalV2VenuesIndex?,
        acceptLanguage: String?,
        ifNoneMatch: String?,
    ): Response<FestivalV2VenuesIndex200Response> = Response.success(fixture("venues"))

    override suspend fun festivalV2VenuesShow(
        venue: Int,
        moersVersion: VenuesApi.MoersVersionFestivalV2VenuesShow?,
        acceptLanguage: String?,
        ifNoneMatch: String?,
    ): Response<FestivalV2VenuesShow200Response> = Response.success(fixture("venue"))
}
