package com.lambdadigamma.moersfestival.notifications

import android.content.Context
import android.os.Build
import dagger.hilt.android.qualifiers.ApplicationContext
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class FestivalNotificationLanguageProvider @Inject constructor(
    @param:ApplicationContext private val context: Context,
) {

    fun currentLanguage(): FestivalNotificationLanguage {
        val configuration = context.resources.configuration
        val locale = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            configuration.locales[0]
        } else {
            @Suppress("DEPRECATION")
            configuration.locale
        }

        return FestivalNotificationLanguage.fromLanguageCode(locale.language)
    }
}
