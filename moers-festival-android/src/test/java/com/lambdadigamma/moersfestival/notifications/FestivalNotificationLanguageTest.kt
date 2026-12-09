package com.lambdadigamma.moersfestival.notifications

import org.junit.jupiter.api.Test
import kotlin.test.assertEquals

class FestivalNotificationLanguageTest {

    @Test
    fun `should use German topic for German language code`() {
        assertEquals(
            FestivalNotificationLanguage.German,
            FestivalNotificationLanguage.fromLanguageCode("de"),
        )
    }

    @Test
    fun `should use English topic for English language code`() {
        assertEquals(
            FestivalNotificationLanguage.English,
            FestivalNotificationLanguage.fromLanguageCode("en"),
        )
    }

    @Test
    fun `should fall back to English topic for unsupported language code`() {
        assertEquals(
            FestivalNotificationLanguage.English,
            FestivalNotificationLanguage.fromLanguageCode("fr"),
        )
    }
}
