package com.lambdadigamma.events.presentation.detail

import android.os.Parcelable
import com.lambdadigamma.core.geo.Point
import com.lambdadigamma.pages.content.Picture
import kotlinx.parcelize.Parcelize

@Parcelize
data class PlaceDisplayable(
    val id: Long,
    val name: String,
    val point: Point,
    val addressLine1: String,
    val addressLine2: String,
    /** The picture of the venue, shown at the top of its detail. */
    val image: Picture? = null,
): Parcelable