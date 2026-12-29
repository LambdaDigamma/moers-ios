package com.lambdadigamma.festival.api

import okhttp3.Interceptor
import okhttp3.OkHttpClient
import okhttp3.Protocol
import okhttp3.Request
import okhttp3.Response
import okhttp3.ResponseBody.Companion.toResponseBody
import org.junit.jupiter.api.Test
import java.io.File
import kotlin.test.assertEquals
import kotlin.test.assertNull

class FestivalHeadersInterceptorTest {

    @Test
    fun `sends the version and the user's languages`() {
        val request = send(FestivalHeadersInterceptor(version = "2026-12-01", languageTags = { listOf("de-DE", "en-US", "fr") }))

        assertEquals("2026-12-01", request.header("Moers-Version"))
        assertEquals("de-DE, en-US;q=0.9, fr;q=0.8", request.header("Accept-Language"))
    }

    @Test
    fun `leaves out Accept-Language without languages`() {
        val request = send(FestivalHeadersInterceptor(version = "2026-12-01", languageTags = { emptyList() }))

        assertNull(request.header("Accept-Language"))
    }

    @Test
    fun `the version is the info version of the API document`() {
        val document = File("../../../api/openapi-festival.yml").readText()
        val version = Regex("""^  version: '([^']+)'""", RegexOption.MULTILINE).find(document)!!.groupValues[1]

        assertEquals(version, BuildConfig.MOERS_VERSION)
    }

    private fun send(interceptor: FestivalHeadersInterceptor): Request {
        var captured: Request? = null
        val client = OkHttpClient.Builder()
            .addInterceptor(interceptor)
            .addInterceptor(Interceptor { chain ->
                captured = chain.request()
                Response.Builder()
                    .request(chain.request())
                    .protocol(Protocol.HTTP_1_1)
                    .code(200)
                    .message("OK")
                    .body("{}".toResponseBody())
                    .build()
            })
            .build()
        client.newCall(Request.Builder().url("https://moers.app/api/v2/festival/events").build()).execute().close()
        return requireNotNull(captured)
    }
}
