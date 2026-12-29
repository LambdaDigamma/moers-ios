package com.lambdadigamma.map.data.repository

import com.lambdadigamma.events.data.EventRepository
import com.lambdadigamma.events.domain.Venue
import com.lambdadigamma.map.data.FestivalMapGeoJsonParser
import com.lambdadigamma.map.data.model.FestivalMapLayerType
import com.lambdadigamma.map.data.source.FestivalMapAssetSource
import com.lambdadigamma.map.data.source.FestivalMapCacheSource
import com.lambdadigamma.map.data.source.FestivalMapRemoteSource
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.flowOf
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class FestivalMapRepositoryTest {

    @Test
    fun `should prefer cached layer over bundled asset`() = kotlinx.coroutines.test.runTest {
        val assetSource = FakeFestivalMapAssetSource()
        val cacheSource = FakeFestivalMapCacheSource(
            values = mutableMapOf(
                FestivalMapLayerType.Surfaces to featureCollection("Cache"),
            ),
        )
        val objectUnderTest = createRepository(
            assetSource = assetSource,
            cacheSource = cacheSource,
        )

        val result = objectUnderTest.loadLayers()

        assertEquals("Cache", result.first().features.single().name)
    }

    @Test
    fun `should fall back to bundled asset when cache is missing`() = kotlinx.coroutines.test.runTest {
        val assetSource = FakeFestivalMapAssetSource(
            values = FestivalMapLayerType.entries.associateWith { featureCollection("Bundled ${it.remoteKey}") },
        )
        val objectUnderTest = createRepository(
            assetSource = assetSource,
            cacheSource = FakeFestivalMapCacheSource(),
        )

        val result = objectUnderTest.loadLayers()

        assertEquals("Bundled surfaces", result.first().features.single().name)
    }

    @Test
    fun `should keep existing cached layer when remote refresh data is invalid`() = kotlinx.coroutines.test.runTest {
        val cacheSource = FakeFestivalMapCacheSource(
            values = mutableMapOf(
                FestivalMapLayerType.Surfaces to featureCollection("Cached"),
            ),
        )
        val remoteSource = FakeFestivalMapRemoteSource(
            values = mutableMapOf(
                FestivalMapLayerType.Surfaces to Result.success("{invalid"),
            ),
        )
        val objectUnderTest = createRepository(
            cacheSource = cacheSource,
            remoteSource = remoteSource,
        )

        val refreshResult = objectUnderTest.refreshLayers(force = true)
        val result = objectUnderTest.loadLayers()

        assertTrue(refreshResult.isFailure)
        assertEquals("Cached", result.first().features.single().name)
        assertEquals("Cached", cacheSource.values[FestivalMapLayerType.Surfaces]?.let(::extractName))
    }

    @Test
    fun `every refresh downloads the layers and only a forced one revalidates them`() = kotlinx.coroutines.test.runTest {
        val cacheSource = FakeFestivalMapCacheSource()
        val remoteSource = FakeFestivalMapRemoteSource(
            values = mutableMapOf(FestivalMapLayerType.Stages to Result.success(featureCollection("Remote"))),
        )
        val objectUnderTest = createRepository(cacheSource = cacheSource, remoteSource = remoteSource)

        assertTrue(objectUnderTest.refreshLayers(force = false).isSuccess)
        assertTrue(objectUnderTest.refreshLayers(force = false).isSuccess)
        assertEquals(listOf(false, false, false, false), remoteSource.forcedRequests)

        remoteSource.forcedRequests.clear()
        assertTrue(objectUnderTest.refreshLayers(force = true).isSuccess)
        assertEquals(listOf(true, true), remoteSource.forcedRequests)
        assertEquals("Remote", cacheSource.values[FestivalMapLayerType.Stages]?.let(::extractName))
    }

    @Test
    fun `should observe the venues of the program as places`() = kotlinx.coroutines.test.runTest {
        val venue = Venue(
            id = 3,
            name = "Festivalhalle",
            streetName = "Filder Straße",
            streetNumber = "142",
            addressAddition = null,
            postalCode = "47447",
            postalTown = "Moers",
            latitude = 51.44,
            longitude = 6.62,
            image = null,
        )
        val eventRepository = mockk<EventRepository> { every { venues() } returns flowOf(listOf(venue)) }
        val objectUnderTest = createRepository(eventRepository = eventRepository)

        val place = objectUnderTest.observePlaces().first().single()

        assertEquals(3L, place.id)
        assertEquals("Filder Straße 142", place.addressLine1)
        assertEquals("47447 Moers", place.addressLine2)
    }

    private fun createRepository(
        assetSource: FakeFestivalMapAssetSource = FakeFestivalMapAssetSource(),
        cacheSource: FakeFestivalMapCacheSource = FakeFestivalMapCacheSource(),
        remoteSource: FakeFestivalMapRemoteSource = FakeFestivalMapRemoteSource(),
        eventRepository: EventRepository = mockk(relaxed = true),
    ): FestivalMapRepository {
        return DefaultFestivalMapRepository(
            assetSource = assetSource,
            cacheSource = cacheSource,
            remoteSource = remoteSource,
            parser = FestivalMapGeoJsonParser(),
            eventRepository = eventRepository,
        )
    }

    private fun featureCollection(name: String): String {
        return """
            {
              "type": "FeatureCollection",
              "features": [
                {
                  "type": "Feature",
                  "properties": {
                    "name": "$name",
                    "type": "area"
                  },
                  "geometry": {
                    "type": "Polygon",
                    "coordinates": [
                      [
                        [6.618446, 51.439696],
                        [6.618439, 51.439668],
                        [6.618181, 51.439695],
                        [6.618446, 51.439696]
                      ]
                    ]
                  }
                }
              ]
            }
        """.trimIndent()
    }

    private fun extractName(rawJson: String): String {
        return FestivalMapGeoJsonParser()
            .parseLayer(FestivalMapLayerType.Surfaces, rawJson)
            .features
            .single()
            .name
            .orEmpty()
    }
}

private class FakeFestivalMapAssetSource(
    val values: Map<FestivalMapLayerType, String> = FestivalMapLayerType.entries.associateWith {
        """
            {
              "type": "FeatureCollection",
              "features": [
                {
                  "type": "Feature",
                  "properties": {
                    "name": "Asset ${it.remoteKey}",
                    "type": "area"
                  },
                  "geometry": {
                    "type": "Polygon",
                    "coordinates": [
                      [
                        [6.618446, 51.439696],
                        [6.618439, 51.439668],
                        [6.618181, 51.439695],
                        [6.618446, 51.439696]
                      ]
                    ]
                  }
                }
              ]
            }
        """.trimIndent()
    },
) : FestivalMapAssetSource {

    override fun readLayer(type: FestivalMapLayerType): String {
        return checkNotNull(values[type]) { "Missing asset for ${type.remoteKey}" }
    }
}

private class FakeFestivalMapCacheSource(
    val values: MutableMap<FestivalMapLayerType, String> = mutableMapOf(),
) : FestivalMapCacheSource {

    override fun readLayer(type: FestivalMapLayerType): String? = values[type]

    override fun writeLayer(
        type: FestivalMapLayerType,
        rawJson: String,
    ) {
        values[type] = rawJson
    }
}

private class FakeFestivalMapRemoteSource(
    private val values: MutableMap<FestivalMapLayerType, Result<String>> = mutableMapOf(),
) : FestivalMapRemoteSource {

    val forcedRequests = mutableListOf<Boolean>()

    override suspend fun fetchLayerUrls(force: Boolean): Map<FestivalMapLayerType, String> {
        forcedRequests += force
        return values.keys.associateWith { type -> "https://moers.app/fgd/${type.remoteKey}.geojson" }
    }

    override suspend fun download(url: String, force: Boolean): String {
        forcedRequests += force
        val type = values.keys.first { url.endsWith("/${it.remoteKey}.geojson") }
        return values.getValue(type).getOrThrow()
    }
}
