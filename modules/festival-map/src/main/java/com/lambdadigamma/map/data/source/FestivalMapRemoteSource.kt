package com.lambdadigamma.map.data.source

import com.lambdadigamma.festival.api.FestivalApi
import com.lambdadigamma.festival.api.generated.apis.MapApi
import com.lambdadigamma.festival.api.requireBody
import com.lambdadigamma.map.data.model.FestivalMapLayerType
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.OkHttpClient
import okhttp3.Request
import java.io.IOException
import javax.inject.Inject

/** [force] revalidates fresh cached responses with the server (see FestivalApi). */
internal interface FestivalMapRemoteSource {
    /** Where the GeoJSON of each layer the app knows lives; layers with unknown keys are skipped. */
    suspend fun fetchLayerUrls(force: Boolean): Map<FestivalMapLayerType, String>

    suspend fun download(url: String, force: Boolean): String
}

/** Reads `v2/festival/map/layers` and downloads the files with the app's one HTTP client. */
internal class DefaultFestivalMapRemoteSource @Inject constructor(
    private val mapApi: FestivalApi<MapApi>,
    private val client: FestivalApi<OkHttpClient>,
) : FestivalMapRemoteSource {

    override suspend fun fetchLayerUrls(force: Boolean): Map<FestivalMapLayerType, String> =
        mapApi.forRefresh(force).festivalV2MapLayersIndex().requireBody().data
            .mapNotNull { layer -> FestivalMapLayerType.fromKey(layer.key)?.let { type -> type to layer.url } }
            .toMap()

    override suspend fun download(url: String, force: Boolean): String = withContext(Dispatchers.IO) {
        client.forRefresh(force).newCall(Request.Builder().url(url).build()).execute().use { response ->
            if (!response.isSuccessful) {
                throw IOException("GeoJSON request failed with ${response.code}: $url")
            }
            response.body.string()
        }
    }
}
