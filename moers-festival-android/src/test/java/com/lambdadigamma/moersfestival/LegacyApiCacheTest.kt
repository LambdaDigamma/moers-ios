package com.lambdadigamma.moersfestival

import org.junit.jupiter.api.Test
import java.io.File
import kotlin.io.path.createTempDirectory
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class LegacyApiCacheTest {

    @Test
    fun `deletes the v1 HTTP cache once and leaves everything else`() {
        val dataDirectory = createTempDirectory("data").toFile()
        val legacyCache = File(dataDirectory, "app_service_api_cache/journal").apply {
            parentFile!!.mkdirs()
            writeText("cached")
        }
        val database = File(dataDirectory, "databases/moers_festival_db").apply {
            parentFile!!.mkdirs()
            writeText("db")
        }

        assertTrue(LegacyApiCache.delete(dataDirectory))
        assertFalse(legacyCache.parentFile!!.exists())
        assertTrue(database.exists())
        assertFalse(LegacyApiCache.delete(dataDirectory))

        dataDirectory.deleteRecursively()
    }
}
