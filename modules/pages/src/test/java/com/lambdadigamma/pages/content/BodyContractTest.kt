package com.lambdadigamma.pages.content

import kotlinx.serialization.descriptors.elementNames
import org.junit.jupiter.api.Test
import java.io.File
import kotlin.test.assertEquals

/**
 * The stored body blocks use the API's block type names, so a new block type in
 * api/openapi-festival.yml shows up here as a missing BodyBlock.
 */
class BodyContractTest {

    @Test
    fun `BodyBlock has one variant per block type of the API document`() {
        val variants = BodyBlock.serializer().descriptor.getElementDescriptor(1).elementNames.toSet()

        assertEquals(contentBlockTypes(), variants)
    }

    private fun contentBlockTypes(): Set<String> {
        val lines = File("../../api/openapi-festival.yml").readLines()
        val start = lines.indexOfFirst { it == "    ContentBlock:" }
        return lines.drop(start)
            .dropWhile { it.trim() != "mapping:" }
            .drop(1)
            .takeWhile { it.startsWith("          ") }
            .map { it.trim().substringBefore(":") }
            .toSet()
    }
}
