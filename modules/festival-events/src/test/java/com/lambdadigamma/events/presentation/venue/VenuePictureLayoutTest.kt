package com.lambdadigamma.events.presentation.venue

import com.lambdadigamma.pages.content.Picture
import org.junit.jupiter.api.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

class VenuePictureLayoutTest {

    @Test
    fun `reserves the shape of a picture of known size`() {
        assertEquals(1.5f, picture(width = 1200, height = 800).headerAspectRatio())
    }

    @Test
    fun `reserves nothing for a picture of unknown size`() {
        assertNull(picture(width = null, height = 800).headerAspectRatio())
        assertNull(picture(width = 1200, height = null).headerAspectRatio())
        assertNull(picture(width = 0, height = 800).headerAspectRatio())
        assertNull(picture(width = 1200, height = -1).headerAspectRatio())
    }

    @Test
    fun `very tall and very wide pictures are cropped`() {
        assertEquals(0.8f, picture(width = 400, height = 1200).headerAspectRatio())
        assertEquals(21f / 9f, picture(width = 3000, height = 500).headerAspectRatio())
    }

    private fun picture(width: Int?, height: Int?) =
        Picture(url = "https://www.moers-festival.de/venue.jpg", width = width, height = height)
}
