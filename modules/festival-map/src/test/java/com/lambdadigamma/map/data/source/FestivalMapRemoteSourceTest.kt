package com.lambdadigamma.map.data.source

import com.lambdadigamma.festival.api.FestivalJson
import com.lambdadigamma.festival.api.generated.apis.MapApi
import com.lambdadigamma.festival.api.generated.models.FestivalV2MapLayersIndex200Response
import com.lambdadigamma.map.data.model.FestivalMapLayerType
import kotlinx.coroutines.test.runTest
import okhttp3.Interceptor
import okhttp3.OkHttpClient
import okhttp3.Protocol
import okhttp3.Response
import okhttp3.ResponseBody.Companion.toResponseBody
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.assertThrows
import java.io.IOException
import kotlin.test.assertEquals

class FestivalMapRemoteSourceTest {

    private val mapApi = object : MapApi {
        override suspend fun festivalV2MapLayersIndex(
            moersVersion: MapApi.MoersVersionFestivalV2MapLayersIndex?,
            acceptLanguage: String?,
            ifNoneMatch: String?,
        ): retrofit2.Response<FestivalV2MapLayersIndex200Response> {
            val fixture = requireNotNull(javaClass.getResource("/fixtures/map-layers.json")).readText()
            val layers = FestivalJson.decodeFromString<FestivalV2MapLayersIndex200Response>(fixture)
            return retrofit2.Response.success(
                layers.copy(data = layers.data + layers.data.first().copy(key = "fireworks")),
            )
        }
    }

    @Test
    fun `maps the layers the app knows to their files and skips the others`() = runTest {
        val urls = DefaultFestivalMapRemoteSource(mapApi, client(200, "{}")).fetchLayerUrls()

        assertEquals(FestivalMapLayerType.entries.toSet(), urls.keys)
        assertEquals("http://localhost/fgd/medical_service.geojson", urls[FestivalMapLayerType.MedicalService])
    }

    @Test
    fun `downloads a file with the shared client`() = runTest {
        val body = """{"type":"FeatureCollection","features":[]}"""

        assertEquals(body, DefaultFestivalMapRemoteSource(mapApi, client(200, body)).download("https://moers.app/fgd/stages.geojson"))
    }

    @Test
    fun `fails on an unsuccessful download`() = runTest {
        assertThrows<IOException> {
            DefaultFestivalMapRemoteSource(mapApi, client(404, "")).download("https://moers.app/fgd/stages.geojson")
        }
    }

    private fun client(code: Int, body: String) = OkHttpClient.Builder()
        .addInterceptor(Interceptor { chain ->
            Response.Builder()
                .request(chain.request())
                .protocol(Protocol.HTTP_1_1)
                .code(code)
                .message("status")
                .body(body.toResponseBody())
                .build()
        })
        .build()
}
