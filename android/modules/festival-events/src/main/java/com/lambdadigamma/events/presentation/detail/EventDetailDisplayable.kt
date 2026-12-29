package com.lambdadigamma.events.presentation.detail

import android.os.Parcelable
import com.lambdadigamma.events.domain.ScheduleDisplayMode
import com.lambdadigamma.events.presentation.EventUtilities
import com.lambdadigamma.pages.content.BodyBlock
import com.lambdadigamma.pages.content.Picture
import kotlinx.parcelize.IgnoredOnParcel
import kotlinx.parcelize.Parcelize
import java.util.Date

@Parcelize
data class EventDetailDisplayable(
    val id: Int,
    val title: String,
    val startDate: Date?,
    val endDate: Date?,
    val artists: List<String>,
    val place: PlaceDisplayable?,
    val image: Picture? = null,
    val body: List<BodyBlock> = emptyList(),
    val isOpenEnd: Boolean,
    val scheduleDisplayMode: ScheduleDisplayMode = ScheduleDisplayMode.DATE_TIME,
    val isFavorite: Boolean = false,
) : Parcelable {

    @IgnoredOnParcel
    val showsDateComponent: Boolean = scheduleDisplayMode.showsDateComponent

    @IgnoredOnParcel
    val showsTimeComponent: Boolean = scheduleDisplayMode.showsTimeComponent

    @IgnoredOnParcel
    val dateRange: ClosedRange<Date>? = if (showsTimeComponent) EventUtilities.dateRange(startDate, endDate) else null

}
