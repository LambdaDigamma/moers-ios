package com.lambdadigamma.festival.api

import okhttp3.Cache
import okhttp3.OkHttpClient
import okhttp3.Request
import org.junit.jupiter.api.AfterEach
import org.junit.jupiter.api.Test
import java.net.ServerSocket
import java.util.Collections
import kotlin.concurrent.thread
import kotlin.io.path.createTempDirectory
import kotlin.test.assertEquals
import kotlin.test.assertNull

/**
 * Talks to a small HTTP server on localhost through a real OkHttp cache: a fresh response is
 * reused by the cached client, the revalidating client asks the server again (with the ETag)
 * and gets the cached body back on `304`, without the server sending it again.
 */
class RevalidationTest {

    private val server = ServerSocket(0)
    private val requests = Collections.synchronizedList(mutableListOf<List<String>>())
    private val cacheDirectory = createTempDirectory("festival-cache").toFile()

    init {
        thread(isDaemon = true) {
            while (!server.isClosed) {
                val socket = runCatching { server.accept() }.getOrNull() ?: break
                socket.use {
                    val reader = it.getInputStream().bufferedReader()
                    val headers = generateSequence { reader.readLine() }.takeWhile { line -> line.isNotEmpty() }.toList()
                    requests += headers
                    val revalidation = headers.any { header -> header.startsWith("If-None-Match:", ignoreCase = true) }
                    val response = if (revalidation) {
                        "HTTP/1.1 304 Not Modified\r\nETag: \"v1\"\r\nCache-Control: max-age=300, public\r\nConnection: close\r\n\r\n"
                    } else {
                        val body = """{"data":[]}"""
                        "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nETag: \"v1\"\r\n" +
                            "Cache-Control: max-age=300, public\r\nContent-Length: ${body.length}\r\nConnection: close\r\n\r\n$body"
                    }
                    it.getOutputStream().apply { write(response.toByteArray()); flush() }
                }
            }
        }
    }

    @AfterEach
    fun tearDown() {
        server.close()
        cacheDirectory.deleteRecursively()
    }

    @Test
    fun `a forced refresh revalidates a fresh cached response`() {
        val cached = OkHttpClient.Builder().cache(Cache(cacheDirectory, 1024L * 1024L)).build()
        val clients = FestivalApi(
            cached = cached,
            revalidating = cached.newBuilder().addInterceptor(RevalidateInterceptor()).build(),
        )

        assertEquals("""{"data":[]}""", get(clients.forRefresh(force = false)))
        assertEquals("""{"data":[]}""", get(clients.forRefresh(force = false)))
        assertEquals(1, requests.size, "a fresh response is served from the cache")

        assertEquals("""{"data":[]}""", get(clients.forRefresh(force = true)))
        assertEquals(2, requests.size, "a forced refresh asks the server")
        val revalidation = requests[1]
        assertEquals(true, revalidation.any { it.equals("Cache-Control: max-age=0", ignoreCase = true) }, "$revalidation")
        assertEquals(true, revalidation.any { it.equals("If-None-Match: \"v1\"", ignoreCase = true) }, "$revalidation")
        assertNull(requests[0].firstOrNull { it.startsWith("Cache-Control", ignoreCase = true) })
        assertEquals(true, requests[1].any { it.startsWith("User-Agent: okhttp/5.", ignoreCase = true) }, "runs on the OkHttp the app ships")
    }

    @Test
    fun `no-cache would skip the cache instead of revalidating, which is why max-age=0 is sent`() {
        val cached = OkHttpClient.Builder().cache(Cache(cacheDirectory, 1024L * 1024L)).build()
        val noCache = cached.newBuilder()
            .addInterceptor { chain -> chain.proceed(chain.request().newBuilder().header("Cache-Control", "no-cache").build()) }
            .build()

        get(cached)
        get(noCache)

        assertEquals(false, requests[1].any { it.startsWith("If-None-Match", ignoreCase = true) })
    }

    private fun get(client: OkHttpClient): String =
        client.newCall(Request.Builder().url("http://127.0.0.1:${server.localPort}/api/v2/festival/events").build())
            .execute()
            .use { it.body.string() }
}
