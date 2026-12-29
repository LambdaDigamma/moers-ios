package com.lambdadigamma.parking.list

import com.lambdadigamma.core.geo.GeoJsonPoint
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class ParkingMapPositionTest {
    @Test
    fun usesGeoJsonLongitudeFirst() {
        val result = GeoJsonPoint("Point", listOf(6.6299, 51.4516)).parkingMapPosition()

        assertEquals(51.4516, requireNotNull(result).latitude, 0.000001)
        assertEquals(6.6299, result.longitude, 0.000001)
    }

    @Test
    fun skipsIncompleteAndOutOfBoundsLocations() {
        assertNull(GeoJsonPoint("Point", listOf(6.6299)).parkingMapPosition())
        assertNull(GeoJsonPoint("Point", listOf(6.6299, 91.0)).parkingMapPosition())
        assertNull(GeoJsonPoint("Point", listOf(181.0, 51.4516)).parkingMapPosition())
    }
}
