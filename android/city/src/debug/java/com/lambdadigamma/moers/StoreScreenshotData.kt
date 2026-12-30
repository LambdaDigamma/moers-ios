package com.lambdadigamma.moers

import android.content.res.AssetManager
import com.lambdadigamma.core.geo.Point
import com.lambdadigamma.events.models.Event
import com.lambdadigamma.events.models.EventFilter
import com.lambdadigamma.events.models.EventListBuilder
import com.lambdadigamma.events.ui.EventOverviewUiState
import com.lambdadigamma.fuel.dashboard.FuelDashboardData
import com.lambdadigamma.fuel.list.FuelStationUiState
import com.lambdadigamma.newsfeature.data.NewsArticle
import com.lambdadigamma.newsfeature.ui.NewsUiState
import com.lambdadigamma.parking.ParkingArea
import com.lambdadigamma.parking.ParkingAreaOpeningState
import com.lambdadigamma.parking.ParkingUiState
import com.lambdadigamma.rubbish.RubbishPickupDay
import com.lambdadigamma.rubbish.RubbishScheduleUiState
import com.lambdadigamma.rubbish.RubbishWasteType
import org.json.JSONObject
import java.time.OffsetDateTime
import java.time.ZoneId
import java.util.Date

/** The debug source set bundles the same city fixture as the iOS simulator. */
internal class StoreScreenshotData(assets: AssetManager) {
    private val source = assets.open("de-DE.json").bufferedReader().use { JSONObject(it.readText()) }
    private val city = source.getString("city")
    private val now = OffsetDateTime.parse(source.getString("now")).toInstant()

    private fun <T> rows(key: String, transform: (Int, JSONObject) -> T): List<T> {
        val array = source.getJSONArray(key)
        return List(array.length()) { index -> transform(index + 1, array.getJSONObject(index)) }
    }

    private fun photo(row: JSONObject): String? =
        if (row.isNull("photo")) null else "file:///android_asset/photos/${row.getString("photo")}.jpg"

    val stations = rows("stations") { id, row ->
        FuelStationUiState(
            id = id.toString(),
            brand = row.getString("brand"),
            name = row.getString("street"),
            price = row.getDouble("price"),
            point = Point(latitude = 51.45, longitude = 6.63),
        )
    }

    val fuel = FuelDashboardData(
        type = "Diesel",
        location = city,
        price = stations.map { it.price }.average(),
        numberOfStations = stations.size,
    )

    val parking = ParkingUiState(
        isLoading = false,
        parkingAreas = rows("parking") { id, row ->
            val capacity = row.getInt("capacity")
            ParkingArea(
                id = id, name = row.getString("name"), slug = "garage-$id",
                location = null, currentOpeningState = ParkingAreaOpeningState.OPEN,
                capacity = capacity, occupiedSites = capacity - row.getInt("free"),
                createdAt = null, updatedAt = Date(System.currentTimeMillis() - row.getLong("secondsAgo") * 1000),
            )
        },
    )

    val rubbish = RubbishScheduleUiState(
        streetName = city,
        isLoading = false,
        days = rows("pickups") { _, row ->
            RubbishPickupDay(
                date = OffsetDateTime.parse(row.getString("date")).toLocalDate(),
                types = listOf(RubbishWasteType.valueOf(row.getString("type").uppercase())),
            )
        },
    )

    val news = NewsUiState(
        isLoading = false,
        articles = rows("news") { id, row ->
            NewsArticle(
                id = id.toString(), title = row.getString("title"), link = "https://mein-moers.example/$id",
                summary = row.getString("summary"), imageUrl = photo(row),
                publishedAt = System.currentTimeMillis() - row.getLong("minutesAgo") * 60_000, source = "Mein Moers",
            )
        },
    )

    val events: EventOverviewUiState = run {
        val items = rows("events") { id, row ->
            Event(
                id = id, name = row.getString("name"),
                startDate = OffsetDateTime.parse(row.getString("start")).toInstant().toEpochMilli(),
                endDate = OffsetDateTime.parse(row.getString("end")).toInstant().toEpochMilli(),
                category = row.getString("category"), locationName = row.getString("venue"),
                city = city, imageUrl = photo(row),
            )
        }
        val builder = EventListBuilder(now, ZoneId.of("Europe/Berlin"))
        EventOverviewUiState(
            spotlight = builder.spotlight(items),
            sections = builder.sections(items, EventFilter()),
            favoriteIds = setOf(items.first().id),
            isLoading = false,
        )
    }
}
