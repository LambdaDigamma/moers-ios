package com.lambdadigamma.parking.list

import android.Manifest
import android.content.pm.PackageManager
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.LocalParking
import androidx.compose.material3.Icon
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import com.google.android.gms.maps.CameraUpdateFactory
import com.google.android.gms.maps.model.CameraPosition
import com.google.android.gms.maps.model.LatLng
import com.google.android.gms.maps.model.LatLngBounds
import com.google.maps.android.compose.GoogleMap
import com.google.maps.android.compose.MapProperties
import com.google.maps.android.compose.MarkerComposable
import com.google.maps.android.compose.rememberCameraPositionState
import com.google.maps.android.compose.rememberUpdatedMarkerState
import com.lambdadigamma.core.geo.GeoJsonPoint
import com.lambdadigamma.parking.ParkingArea
import com.lambdadigamma.parking.R

@Composable
internal fun ParkingAreaMap(
    parkingAreas: List<ParkingArea>,
    onSelectParkingArea: (Int) -> Unit,
    modifier: Modifier = Modifier,
) {
    val markers = remember(parkingAreas) {
        parkingAreas.mapNotNull { area ->
            area.location?.parkingMapPosition()?.let { position -> area to position }
        }
    }
    if (markers.isEmpty()) return

    val positions = markers.map { it.second }.distinct()
    val camera = rememberCameraPositionState {
        position = CameraPosition.fromLatLngZoom(positions.first(), 15f)
    }
    var mapLoaded by remember { mutableStateOf(false) }
    val padding = with(LocalDensity.current) { 32.dp.roundToPx() }
    LaunchedEffect(mapLoaded, positions, padding) {
        if (mapLoaded) {
            val update = if (positions.size == 1) {
                CameraUpdateFactory.newLatLngZoom(positions.first(), 15f)
            } else {
                val bounds = LatLngBounds.builder()
                positions.forEach { bounds.include(it) }
                CameraUpdateFactory.newLatLngBounds(bounds.build(), padding)
            }
            camera.move(update)
        }
    }

    val context = LocalContext.current
    val hasLocationPermission = listOf(
        Manifest.permission.ACCESS_COARSE_LOCATION,
        Manifest.permission.ACCESS_FINE_LOCATION,
    ).any { ContextCompat.checkSelfPermission(context, it) == PackageManager.PERMISSION_GRANTED }
    GoogleMap(
        modifier = modifier,
        cameraPositionState = camera,
        properties = MapProperties(isMyLocationEnabled = hasLocationPermission),
        onMapLoaded = { mapLoaded = true },
    ) {
        markers.forEach { (area, position) ->
            key(area.id) {
                MarkerComposable(
                    state = rememberUpdatedMarkerState(position),
                    title = area.name,
                    snippet = if (area.hasLiveData) {
                        stringResource(R.string.parking_free_of_capacity, area.freeSites, area.capacity)
                    } else {
                        stringResource(R.string.parking_no_live_data)
                    },
                    onClick = {
                        onSelectParkingArea(area.id)
                        true
                    },
                ) {
                    Icon(
                        imageVector = Icons.Filled.LocalParking,
                        contentDescription = null,
                        modifier = Modifier.size(32.dp).background(Color(0xFF2196F3), CircleShape).padding(5.dp),
                        tint = Color.White,
                    )
                }
            }
        }
    }
}

internal fun GeoJsonPoint.parkingMapPosition(): LatLng? {
    val longitude = coordinates.getOrNull(0) ?: return null
    val latitude = coordinates.getOrNull(1) ?: return null
    return if (latitude in -90.0..90.0 && longitude in -180.0..180.0) {
        LatLng(latitude, longitude)
    } else null
}
