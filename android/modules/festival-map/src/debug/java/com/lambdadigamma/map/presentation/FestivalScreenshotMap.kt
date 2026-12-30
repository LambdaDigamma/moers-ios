package com.lambdadigamma.map.presentation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import com.lambdadigamma.events.domain.Venue
import com.lambdadigamma.map.data.FestivalMapGeoJsonParser
import com.lambdadigamma.map.data.model.FestivalMapLayerType
import com.lambdadigamma.map.data.repository.toFestivalMapPlace
import java.io.File

/** Render the normal map without starting the live repository or location tracking. */
@Composable
fun FestivalScreenshotMap(directory: File, venues: List<Venue>, onMapLoaded: () -> Unit) {
    val state = remember(directory, venues) {
        val parser = FestivalMapGeoJsonParser()
        MapUiState(
            layers = FestivalMapLayerType.entries.map { type ->
                parser.parseLayer(type, directory.resolve("${type.remoteKey}.geojson").readText())
            },
            places = venues.map(Venue::toFestivalMapPlace),
        )
    }
    MapScreen(
        uiState = state,
        onIntent = {},
        onShowEvent = {},
        hasLocationPermission = false,
        onLocateMe = {},
        onMapLoaded = onMapLoaded,
    )
}
