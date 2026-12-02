package com.lambdadigamma.events.presentation.filter

import android.os.Parcelable
import kotlinx.parcelize.Parcelize

@Parcelize
data class EventVenueFilterOption(
    val id: Long,
    val name: String,
) : Parcelable
