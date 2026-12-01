package com.lambdadigamma.festival.api

import okhttp3.CacheControl
import okhttp3.Interceptor
import okhttp3.Response
import java.util.concurrent.TimeUnit

/**
 * One API (or the HTTP client itself) in two cache modes over the same OkHttp cache:
 * [cached] may answer from the cache while a response is fresh (`max-age`), [revalidating]
 * always asks the server, which answers `304` when the cached copy is still current.
 *
 * Refreshes the user asks for (pull to refresh, a push asking to refresh) use [revalidating];
 * automatic loads use [cached].
 */
class FestivalApi<T : Any>(
    val cached: T,
    val revalidating: T,
) {
    fun forRefresh(force: Boolean): T = if (force) revalidating else cached
}

/**
 * Sends `Cache-Control: max-age=0`, so OkHttp treats a cached response as stale and revalidates
 * it with `If-None-Match` (a `304` keeps the cached body). `no-cache` would make OkHttp 4 skip
 * its cache for the request and download the full response every time.
 */
class RevalidateInterceptor : Interceptor {

    override fun intercept(chain: Interceptor.Chain): Response =
        chain.proceed(chain.request().newBuilder().cacheControl(REVALIDATE).build())

    private companion object {
        val REVALIDATE: CacheControl = CacheControl.Builder().maxAge(0, TimeUnit.SECONDS).build()
    }
}
