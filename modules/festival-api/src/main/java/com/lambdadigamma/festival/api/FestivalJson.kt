package com.lambdadigamma.festival.api

import kotlinx.serialization.KSerializer
import kotlinx.serialization.descriptors.PrimitiveKind
import kotlinx.serialization.descriptors.PrimitiveSerialDescriptor
import kotlinx.serialization.descriptors.SerialDescriptor
import kotlinx.serialization.encoding.Decoder
import kotlinx.serialization.encoding.Encoder
import kotlinx.serialization.json.Json
import kotlinx.serialization.modules.SerializersModule
import kotlin.time.Instant

/**
 * The JSON configuration of the festival API: unknown keys are ignored (a version may add
 * optional fields) and dates are ISO 8601 strings.
 */
val FestivalJson: Json = Json {
    ignoreUnknownKeys = true
    serializersModule = SerializersModule {
        contextual(Instant::class, Iso8601InstantSerializer)
    }
}

internal object Iso8601InstantSerializer : KSerializer<Instant> {

    override val descriptor: SerialDescriptor =
        PrimitiveSerialDescriptor("com.lambdadigamma.festival.api.Instant", PrimitiveKind.STRING)

    override fun deserialize(decoder: Decoder): Instant = Instant.parse(decoder.decodeString())

    override fun serialize(encoder: Encoder, value: Instant) = encoder.encodeString(value.toString())
}
