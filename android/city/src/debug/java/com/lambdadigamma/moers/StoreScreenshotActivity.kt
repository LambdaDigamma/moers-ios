package com.lambdadigamma.moers

import android.content.Context
import android.content.res.Configuration
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.text.input.rememberTextFieldState
import com.lambdadigamma.core.Resource
import com.lambdadigamma.core.theme.MeinMoersTheme
import com.lambdadigamma.events.ui.EventOverviewContent
import com.lambdadigamma.fuel.dashboard.FuelDashboardContent
import com.lambdadigamma.fuel.data.FuelType
import com.lambdadigamma.fuel.list.FuelStationListContent
import com.lambdadigamma.moers.dashboard.DashboardContent
import com.lambdadigamma.moers.ui.AppScaffold
import com.lambdadigamma.moers.ui.AppTab
import com.lambdadigamma.newsfeature.ui.NewsContent
import com.lambdadigamma.parking.dashboard.DashboardParkingCard
import com.lambdadigamma.parking.list.ParkingAreasContent
import com.lambdadigamma.rubbish.dashboard.DashboardRubbishCard
import com.lambdadigamma.rubbish.ui.RubbishListContent
import java.util.Locale
import java.util.TimeZone

/** Debug-only entry point. Render the production composables without starting network or location requests. */
class StoreScreenshotActivity : ComponentActivity() {
    override fun attachBaseContext(base: Context) {
        val config = Configuration(base.resources.configuration)
        config.setLocale(Locale.GERMANY)
        super.attachBaseContext(base.createConfigurationContext(config))
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        Locale.setDefault(Locale.GERMANY)
        TimeZone.setDefault(TimeZone.getTimeZone("Europe/Berlin"))
        val data = StoreScreenshotData(assets)
        val screen = intent.getStringExtra("screen")
        val tab = when (screen) {
            "events" -> AppTab.EVENTS
            "news" -> AppTab.NEWS
            else -> AppTab.DASHBOARD
        }
        setContent {
            MeinMoersTheme(darkTheme = false) {
                AppScaffold(selectedTab = tab, onSelect = {}) {
                    when (screen) {
                        "home" -> DashboardContent(onAction = {}, onOpenSettings = {}) {
                            FuelDashboardContent(Resource.success(data.fuel)) {}
                            DashboardRubbishCard(data.rubbish.copy(days = data.rubbish.days.take(3)), {}, {})
                            DashboardParkingCard(data.parking.copy(parkingAreas = data.parking.parkingAreas.take(4)), {})
                        }
                        "events" -> EventOverviewContent(
                            uiState = data.events, onSelectEvent = {}, queryState = rememberTextFieldState(),
                            onRefresh = {}, onSelectDateFilter = {}, onToggleOnline = {},
                            onToggleFavorites = {}, onResetFilters = {},
                        )
                        "parking" -> ParkingAreasContent(data.parking, {}, {}, {})
                        "rubbish" -> RubbishListContent(
                            data.rubbish, {}, {}, {}, {},
                            // Begin at the reminder prompt, below the street selector.
                            listState = rememberLazyListState(
                                initialFirstVisibleItemIndex = 1,
                                initialFirstVisibleItemScrollOffset = -3,
                            ),
                        )
                        "news" -> NewsContent(data.news, onRefresh = {})
                        "fuel" -> FuelStationListContent(Resource.success(data.stations), FuelType.DIESEL, {}, {}, {})
                        else -> error("Unknown city screenshot: $screen")
                    }
                }
            }
        }
    }
}
