package com.lambdadigamma.pages.content

import androidx.room.TypeConverter
import kotlinx.serialization.json.Json

/** Stores bodies, pictures and videos as JSON columns. */
class BodyConverters {

    @TypeConverter
    fun bodyToJson(body: List<BodyBlock>?): String? = body?.let { json.encodeToString(it) }

    @TypeConverter
    fun bodyFromJson(value: String?): List<BodyBlock>? = value?.let { json.decodeFromString(it) }

    @TypeConverter
    fun pictureToJson(picture: Picture?): String? = picture?.let { json.encodeToString(it) }

    @TypeConverter
    fun pictureFromJson(value: String?): Picture? = value?.let { json.decodeFromString(it) }

    @TypeConverter
    fun videoToJson(video: VideoClip?): String? = video?.let { json.encodeToString(it) }

    @TypeConverter
    fun videoFromJson(value: String?): VideoClip? = value?.let { json.decodeFromString(it) }

    private companion object {
        val json = Json { ignoreUnknownKeys = true }
    }
}
