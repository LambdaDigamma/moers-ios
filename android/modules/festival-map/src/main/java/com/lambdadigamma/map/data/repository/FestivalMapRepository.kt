package com.lambdadigamma.map.data.repository

import com.lambdadigamma.core.extensions.resultOf
import com.lambdadigamma.events.data.EventRepository
import com.lambdadigamma.events.domain.Venue
import com.lambdadigamma.map.data.FestivalMapGeoJsonParser
import com.lambdadigamma.map.data.model.FestivalMapLayer
import com.lambdadigamma.map.data.model.FestivalMapLayerType
import com.lambdadigamma.map.data.model.FestivalMapPlace
import com.lambdadigamma.map.data.source.FestivalMapAssetSource
import com.lambdadigamma.map.data.source.FestivalMapCacheSource
import com.lambdadigamma.map.data.source.FestivalMapRemoteSource
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.withContext
import javax.inject.Inject

internal interface FestivalMapRepository {
    suspend fun loadLayers(): List<FestivalMapLayer>

    fun observePlaces(): Flow<List<FestivalMapPlace>>

    suspend fun refreshLayers(force: Boolean = false): Result<Unit>
}

internal class DefaultFestivalMapRepository @Inject constructor(
    private val assetSource: FestivalMapAssetSource,
    private val cacheSource: FestivalMapCacheSource,
    private val remoteSource: FestivalMapRemoteSource,
    private val parser: FestivalMapGeoJsonParser,
    private val eventRepository: EventRepository,
) : FestivalMapRepository {

    override suspend fun loadLayers(): List<FestivalMapLayer> = withContext(Dispatchers.IO) {
        FestivalMapLayerType.entries.map(::loadLayer)
    }

    override fun observePlaces(): Flow<List<FestivalMapPlace>> {
        return eventRepository.venues()
            .map { venues ->
                venues.map(Venue::toFestivalMapPlace)
            }
    }

    /**
     * Downloads every layer the API lists. Without [force], fresh responses come from the HTTP
     * cache (see FestivalApi), so opening the map does not reach the server each time.
     */
    override suspend fun refreshLayers(force: Boolean): Result<Unit> = withContext(Dispatchers.IO) {
        resultOf<Unit> {
            val urls = remoteSource.fetchLayerUrls(force)
            var firstFailure: Exception? = null

            FestivalMapLayerType.entries.forEach { layerType ->
                val url = urls[layerType] ?: return@forEach
                resultOf {
                    val rawJson = remoteSource.download(url, force)
                    parser.parseLayer(layerType, rawJson)
                    cacheSource.writeLayer(layerType, rawJson)
                }.onFailure { throwable ->
                    if (firstFailure == null) {
                        firstFailure = throwable as? Exception
                    }
                }
            }

            firstFailure?.let { throw it }
        }
    }

    private fun loadLayer(type: FestivalMapLayerType): FestivalMapLayer {
        val cachedLayer = cacheSource
            .readLayer(type)
            ?.let { rawJson -> resultOf { parser.parseLayer(type, rawJson) }.getOrNull() }

        if (cachedLayer != null) {
            return cachedLayer
        }

        return parser.parseLayer(
            type = type,
            rawJson = assetSource.readLayer(type),
        )
    }
}

internal fun Venue.toFestivalMapPlace(): FestivalMapPlace {
    return FestivalMapPlace(
        id = id,
        name = name,
        point = com.lambdadigamma.map.data.model.FestivalMapCoordinate(
            latitude = latitude,
            longitude = longitude,
        ),
        addressLine1 = addressLine1,
        addressLine2 = addressLine2,
    )
}
