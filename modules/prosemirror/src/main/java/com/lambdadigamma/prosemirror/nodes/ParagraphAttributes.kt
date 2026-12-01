package com.lambdadigamma.prosemirror.nodes

import android.os.Parcelable
import kotlinx.parcelize.Parcelize

@Parcelize
data class ParagraphAttributes(
    val textAlignment: TextAlignment = TextAlignment.LEFT,
): Parcelable