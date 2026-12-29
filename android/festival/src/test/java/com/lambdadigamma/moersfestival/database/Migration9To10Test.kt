package com.lambdadigamma.moersfestival.database

import androidx.sqlite.SQLiteConnection
import androidx.sqlite.SQLiteStatement
import androidx.sqlite.execSQL
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.io.TempDir
import java.io.File
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/**
 * Runs MIGRATION_9_10 on a database created from the exported 9.json and validates the result
 * against 10.json with Room's MigrationTestHelper, on the bundled SQLite driver of the JVM.
 */
class Migration9To10Test {

    @TempDir
    lateinit var directory: File

    private val file by lazy { File(directory, "festival.db") }

    @Test
    fun `migrates to the schema of version 10`() {
        val helper = migrationTestHelper(file)
        helper.createDatabase(9).use { version9 ->
            version9.execSQL(
                "INSERT INTO places (id, lat, lng, name, tags) VALUES (7, 51.4, 6.6, 'Festivalhalle', '[]')",
            )
        }

        helper.runMigrationsAndValidate(10, listOf(MIGRATION_9_10)).use { version10 ->
            val tables = version10.tableNames()
            val created = listOf(
                "events",
                "venues",
                "event_search_index",
                "news_posts",
                "news_sections",
                "news_section_posts",
            )
            assertTrue(tables.containsAll(created), "creates $created, has $tables")
            listOf("places", "pages", "page_blocks", "favorite_events", "posts").forEach { removed ->
                assertTrue(removed !in tables, "drops $removed")
            }
            assertTrue("image" in version10.columnNames("venues"), "venues store their picture")
        }
    }

    @Test
    fun `keeps the favourites`() {
        val helper = migrationTestHelper(file)
        helper.createDatabase(9).use { version9 ->
            version9.execSQL("INSERT INTO liked_events (id, eventId) VALUES (1, 42)")
            version9.execSQL("INSERT INTO liked_events (id, eventId) VALUES (2, 1337)")
        }

        helper.runMigrationsAndValidate(10, listOf(MIGRATION_9_10)).use { version10 ->
            assertEquals(
                listOf(1L to 42L, 2L to 1337L),
                version10.rows("SELECT id, eventId FROM liked_events ORDER BY id") { getLong(0) to getLong(1) },
            )
        }
    }

    @Test
    fun `the app opens a migrated database and reads its favourites`() = runBlocking {
        migrationTestHelper(file).createDatabase(9).use { version9 ->
            version9.execSQL("INSERT INTO liked_events (id, eventId) VALUES (1, 42)")
        }

        val database = openAppDatabase(file)
        try {
            assertTrue(database.eventDao().isFavoriteEvent(42))
            assertEquals(emptyList(), database.eventDao().getVenues().first())
        } finally {
            database.close()
        }
    }

    private fun SQLiteConnection.tableNames(): Set<String> =
        rows("SELECT name FROM sqlite_master WHERE type = 'table'") { getText(0) }.toSet()

    private fun SQLiteConnection.columnNames(table: String): List<String> =
        rows("PRAGMA table_info(`$table`)") { getText(1) }

    private fun <T> SQLiteConnection.rows(sql: String, read: SQLiteStatement.() -> T): List<T> =
        prepare(sql).use { statement ->
            buildList {
                while (statement.step()) {
                    add(statement.read())
                }
            }
        }
}
