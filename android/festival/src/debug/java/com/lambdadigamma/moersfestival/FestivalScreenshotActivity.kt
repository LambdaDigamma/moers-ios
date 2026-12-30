package com.lambdadigamma.moersfestival

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHostState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import com.lambdadigamma.core.ui.MoersFestivalTheme
import com.lambdadigamma.events.presentation.detail.EventDetailUiState
import com.lambdadigamma.events.presentation.detail.composable.EventDetailScreen
import com.lambdadigamma.events.presentation.timetable.TimetableUiState
import com.lambdadigamma.events.presentation.timetable.composable.TimetableScreen
import com.lambdadigamma.events.presentation.venue.VenueDetailUiState
import com.lambdadigamma.events.presentation.venue.composable.VenueDetailScreen
import com.lambdadigamma.map.presentation.FestivalScreenshotMap
import com.lambdadigamma.moersfestival.ui.AppTab
import com.lambdadigamma.moersfestival.ui.BottomBar
import java.util.TimeZone

/** Launched by screenshots.sh in a fresh debug process for each store image. */
class FestivalScreenshotActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        TimeZone.setDefault(TimeZone.getTimeZone("Europe/Berlin"))
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        val screen = requireNotNull(intent.getStringExtra("screen"))
        val fixtures = FestivalFixtures(filesDir.resolve("festival"))
        setContent {
            MoersFestivalTheme(darkTheme = true) {
                when (screen) {
                    "event_detail" -> EventDetailScreen(
                        uiState = EventDetailUiState(event = fixtures.detail),
                        onIntent = {}, onToggleLike = {}, onShowVenue = {},
                    )
                    "map" -> Tab(FestivalNavKey.Map) {
                        FestivalScreenshotMap(filesDir.resolve("festival/map"), fixtures.mapVenues) {
                            filesDir.resolve("map-ready").createNewFile()
                        }
                    }
                    "venues" -> VenueDetailScreen(
                        uiState = VenueDetailUiState(place = fixtures.venue, events = fixtures.venueEvents),
                        onBack = {}, onShowEvent = {}, onRetry = {},
                    )
                    "events" -> Tab(FestivalNavKey.Timetable) {
                        TimetableScreen(
                            uiState = TimetableUiState(data = fixtures.timetable),
                            onIntent = {},
                            pagerState = rememberPagerState(initialPage = fixtures.timetable.currentIndex) { fixtures.timetable.sections.size },
                            currentIndex = remember { mutableIntStateOf(fixtures.timetable.currentIndex) },
                            snackbarHostState = remember { SnackbarHostState() },
                        )
                    }
                    "info" -> Tab(FestivalNavKey.Info) {
                        InfoScreen(
                            onOpenWeb = {}, onOpenDownload = {}, onOpenNotificationSettings = {},
                            onOpenAppInformation = {}, onOpenLicenses = {},
                        )
                    }
                    else -> error("Unknown screenshot: $screen")
                }
            }
        }
    }

    @Composable
    private fun Tab(key: FestivalNavKey, content: @Composable () -> Unit) {
        Scaffold(bottomBar = { BottomBar(key, AppTab.entries.toTypedArray()) {} }) { padding ->
            Box(Modifier.padding(bottom = padding.calculateBottomPadding())) { content() }
        }
    }
}
