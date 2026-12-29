package com.lambdadigamma.events.presentation.download

import android.os.Parcelable
import kotlinx.parcelize.Parcelize

/** A stored event in the download list; stored events always have their body. */
@Parcelize
data class EventDownloadDisplayable(
    val id: Int,
    val name: String,
    val hasMediaAvailable: Boolean,
    val hasMediaDownloaded: Boolean
): Parcelable
