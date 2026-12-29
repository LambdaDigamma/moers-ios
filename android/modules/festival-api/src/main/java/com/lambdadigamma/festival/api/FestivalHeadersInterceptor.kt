package com.lambdadigamma.festival.api

import android.os.LocaleList
import okhttp3.Interceptor
import okhttp3.Response
import java.util.Locale

/**
 * Pins every request to the API version the client was generated from ([BuildConfig.MOERS_VERSION])
 * and asks for the user's languages, most preferred first.
 */
class FestivalHeadersInterceptor(
    private val version: String = BuildConfig.MOERS_VERSION,
    private val languageTags: () -> List<String> = ::deviceLanguageTags,
) : Interceptor {

    override fun intercept(chain: Interceptor.Chain): Response {
        val request = chain.request().newBuilder()
            .header(MOERS_VERSION_HEADER, version)
            .apply {
                val acceptLanguage = acceptLanguage(languageTags())
                if (acceptLanguage.isNotEmpty()) {
                    header(ACCEPT_LANGUAGE_HEADER, acceptLanguage)
                }
            }
            .build()
        return chain.proceed(request)
    }

    companion object {
        const val MOERS_VERSION_HEADER = "Moers-Version"
        const val ACCEPT_LANGUAGE_HEADER = "Accept-Language"
        private const val MAX_LANGUAGES = 4

        /** `de-DE, en-US;q=0.9, fr;q=0.8` for the tags `de-DE`, `en-US`, `fr`. */
        fun acceptLanguage(languageTags: List<String>): String = languageTags
            .filter { it.isNotBlank() }
            .distinct()
            .take(MAX_LANGUAGES)
            .mapIndexed { index, tag ->
                if (index == 0) tag else String.format(Locale.ROOT, "%s;q=%.1f", tag, 1 - index * 0.1)
            }
            .joinToString(", ")
    }
}

private fun deviceLanguageTags(): List<String> {
    val locales = LocaleList.getDefault()
    return (0 until locales.size()).map { locales[it].toLanguageTag() }
}
