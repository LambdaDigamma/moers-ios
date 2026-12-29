package com.lambdadigamma.moersfestival.notifications

enum class FestivalNotificationLanguage(
    val topic: String,
) {
    German(topic = "all_de"),
    English(topic = "all_en");

    companion object {
        val languageTopics: Set<String> = entries.map { it.topic }.toSet()

        fun fromLanguageCode(languageCode: String?): FestivalNotificationLanguage {
            return when (languageCode?.lowercase()) {
                "de" -> German
                else -> English
            }
        }
    }
}
