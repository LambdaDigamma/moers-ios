package com.lambdadigamma.events.presentation.venue

import com.lambdadigamma.pages.content.Picture

/** Narrowest and widest shape the venue picture is drawn in; pictures beyond it are cropped. */
private const val MIN_ASPECT_RATIO = 4f / 5f
private const val MAX_ASPECT_RATIO = 21f / 9f

/**
 * The width-to-height ratio to reserve for [this] picture before it loads, or null when its size
 * is unknown (the picture then takes the height it loads with).
 */
fun Picture.headerAspectRatio(): Float? {
    val width = width?.takeIf { it > 0 }
    val height = height?.takeIf { it > 0 }
    return if (width != null && height != null) {
        (width.toFloat() / height).coerceIn(MIN_ASPECT_RATIO, MAX_ASPECT_RATIO)
    } else {
        null
    }
}
