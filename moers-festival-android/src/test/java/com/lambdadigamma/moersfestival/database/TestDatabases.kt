package com.lambdadigamma.moersfestival.database

import android.app.Instrumentation
import android.content.Context
import android.content.res.AssetManager
import androidx.room.Room
import androidx.room.RoomDatabase
import androidx.room.testing.MigrationTestHelper
import androidx.sqlite.driver.bundled.BundledSQLiteDriver
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.Dispatchers
import java.io.File

/**
 * Room on the JVM: the databases run on the bundled SQLite driver, so neither a device nor the
 * Android framework database is needed. Room reads nothing from the context of a database with a
 * driver and an explicit journal mode but its database path, and the migration helper reads the
 * exported schemas through its assets, which here are the module's `schemas` directory.
 */
private val schemaDirectory = File("schemas")

private fun testContext(): Context {
    val schemas = mockk<AssetManager> {
        every { open(any()) } answers { File(schemaDirectory, firstArg<String>()).inputStream() }
    }
    return mockk<Context>(relaxed = true) {
        every { assets } returns schemas
        every { getDatabasePath(any()) } answers { File(firstArg<String>()) }
    }
}

/** An empty [AppDatabase] in memory, at the current version. */
internal fun inMemoryAppDatabase(): AppDatabase =
    Room.inMemoryDatabaseBuilder(testContext(), AppDatabase::class.java)
        .setDriver(BundledSQLiteDriver())
        .setJournalMode(RoomDatabase.JournalMode.TRUNCATE)
        .setQueryCoroutineContext(Dispatchers.IO)
        .build()

/** Creates [file] at an exported schema version and migrates it, validating against the schemas. */
internal fun migrationTestHelper(file: File): MigrationTestHelper {
    val context = testContext()
    val instrumentation = mockk<Instrumentation> {
        every { this@mockk.context } returns context
        every { targetContext } returns context
    }
    return MigrationTestHelper(
        instrumentation = instrumentation,
        file = file,
        driver = BundledSQLiteDriver(),
        databaseClass = AppDatabase::class,
    )
}

/** The app's database in [file], opened as the app opens it, with all of its migrations. */
internal fun openAppDatabase(file: File): AppDatabase =
    Room.databaseBuilder(testContext(), AppDatabase::class.java, file.path)
        .setDriver(BundledSQLiteDriver())
        .setJournalMode(RoomDatabase.JournalMode.TRUNCATE)
        .setQueryCoroutineContext(Dispatchers.IO)
        .addMigrations(*ALL_MIGRATIONS)
        .build()
