package com.lambdadigamma.prosemirror.nodes

import android.os.Parcelable
import kotlinx.parcelize.Parcelize

@Parcelize
data class HeadlineAttributes(
    val level: Int = 1,
    val textAlignment: TextAlignment = TextAlignment.LEFT
): Parcelable