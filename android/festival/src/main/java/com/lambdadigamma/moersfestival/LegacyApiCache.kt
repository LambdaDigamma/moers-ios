package com.lambdadigamma.moersfestival

import java.io.File

/**
 * The HTTP cache of the v1 clients (`getDir("service_api_cache")`), unused since the app reads the
 * festival API v2 through its own cache. Deleted on the first start after the upgrade; later
 * starts only check that it is gone.
 */
object LegacyApiCache {

    private const val DIRECTORY = "app_service_api_cache"

    /** Deletes the directory under the app's data directory; true when there was one. */
    fun delete(dataDirectory: File): Boolean {
        val directory = File(dataDirectory, DIRECTORY)
        return directory.exists() && directory.deleteRecursively()
    }
}
