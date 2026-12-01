package com.lambdadigamma.pages.content

import kotlinx.serialization.KSerializer
import kotlinx.serialization.SerializationException
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.serializer
import kotlinx.serialization.json.Json
import timber.log.Timber

/**
 * Room columns that hold the app's own types are a cache format, not a contract: JSON of these
 * types (bodies, pictures, videos, string lists) and enum names, written by the installed app
 * version. Everything in them can be loaded again from the API.
 *
 * A value that no longer decodes (written by another app version, or damaged) is a cache miss:
 * it is logged and the caller drops the row's content instead of crashing or guessing a
 * default; the next refresh writes the row again.
 */
object CachedJson {

    private val json = Json { ignoreUnknownKeys = true }

    val body: KSerializer<List<BodyBlock>> = ListSerializer(BodyBlock.serializer())
    val picture: KSerializer<Picture> = Picture.serializer()
    val video: KSerializer<VideoClip> = VideoClip.serializer()
    val strings: KSerializer<List<String>> = ListSerializer(String.serializer())

    fun <T> encode(serializer: KSerializer<T>, value: T): String = json.encodeToString(serializer, value)

    /** The decoded value, or null (logged) when the stored value is not one of [serializer]'s. */
    fun <T> decode(serializer: KSerializer<T>, value: String, column: String): T? = try {
        json.decodeFromString(serializer, value)
    } catch (exception: SerializationException) {
        Timber.w(exception, "Dropping the cached $column: it does not decode.")
        null
    } catch (exception: IllegalArgumentException) {
        Timber.w(exception, "Dropping the cached $column: it does not decode.")
        null
    }

    /** The enum constant named [name], or null (logged) when this app version has no such constant. */
    inline fun <reified T : Enum<T>> decodeEnum(name: String, column: String): T? =
        enumValues<T>().firstOrNull { it.name == name }
            ?: null.also { Timber.w("Dropping the cached $column: unknown value $name.") }
}
