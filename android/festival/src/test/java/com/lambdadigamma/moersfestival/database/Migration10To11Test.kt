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
 * Runs MIGRATION_10_11 on a database created from the exported 10.json and validates the result
 * against 11.json with Room's MigrationTestHelper, on the bundled SQLite driver of the JVM.
 */
class Migration10To11Test {

    @TempDir
    lateinit var directory: File

    private val file by lazy { File(directory, "festival.db") }

    @Test
    fun `migrates to the schema of version 11`() {
        val helper = migrationTestHelper(file)
        helper.createDatabase(10).close()

        helper.runMigrationsAndValidate(11, listOf(MIGRATION_10_11)).use { version11 ->
            val tables = version11.tableNames()
            assertTrue(tables.containsAll(listOf("news_blocks", "news_block_posts", "news_posts")), "has $tables")
            listOf("news_sections", "news_section_posts").forEach { removed ->
                assertTrue(removed !in tables, "drops $removed")
            }
        }
    }

    @Test
    fun `keeps the stored sections with their posts and bodies`() {
        val helper = migrationTestHelper(file)
        helper.createDatabase(10).use { version10 ->
            version10.storeFeed()
        }

        helper.runMigrationsAndValidate(11, listOf(MIGRATION_10_11)).use { version11 ->
            assertEquals(
                listOf(
                    listOf("latest", "0", "Section", "Neuigkeiten", "List", null, null),
                    listOf("instagram", "1", "Section", "Instagram", "Grid", "@moersfestival", INSTAGRAM_URL),
                ),
                version11.rows(
                    "SELECT id, position, type, title, layout, linkTitle, linkUrl FROM news_blocks ORDER BY position",
                ) { (0 until 7).map { column -> if (isNull(column)) null else getText(column) } },
            )
            assertEquals(
                listOf(Triple("instagram", 1L, 0L), Triple("latest", 1L, 1L), Triple("latest", 2L, 0L)),
                version11.rows("SELECT blockId, postId, position FROM news_block_posts ORDER BY blockId, postId") {
                    Triple(getText(0), getLong(1), getLong(2))
                },
            )
            assertEquals(
                listOf("[]"),
                version11.rows("SELECT body FROM news_posts WHERE id = 1") { getText(0) },
            )
        }
    }

    @Test
    fun `the app opens a migrated database and reads the stored sections`() = runBlocking {
        migrationTestHelper(file).createDatabase(10).use { version10 ->
            version10.storeFeed()
        }

        val database = openAppDatabase(file)
        try {
            val page = database.newsDao().getPage().first()
            assertEquals(listOf("latest", "instagram"), page.map { it.block.id })
            assertEquals(
                listOf(2, 1),
                page.first().entries.sortedBy { it.entry.position }.map { it.post.id },
            )
        } finally {
            database.close()
        }
    }

    /** The news feed as version 10 stores it: two sections that share a post. */
    private fun SQLiteConnection.storeFeed() {
        execSQL(
            "INSERT INTO news_posts (id, kind, title, summary, publishedAt, image, video, url, body) VALUES " +
                "(1, 'Instagram', 'Post 1', NULL, 1000, NULL, NULL, 'https://www.instagram.com/p/1', '[]'), " +
                "(2, 'Article', 'Post 2', 'Summary', 2000, NULL, NULL, 'https://www.moers-festival.de/news/2', NULL)",
        )
        execSQL(
            "INSERT INTO news_sections (id, position, layout, title, linkTitle, linkUrl) VALUES " +
                "('latest', 0, 'List', 'Neuigkeiten', NULL, NULL), " +
                "('instagram', 1, 'Grid', 'Instagram', '@moersfestival', '$INSTAGRAM_URL')",
        )
        execSQL(
            "INSERT INTO news_section_posts (sectionId, postId, position) VALUES " +
                "('latest', 2, 0), ('latest', 1, 1), ('instagram', 1, 0)",
        )
    }

    private companion object {
        const val INSTAGRAM_URL = "https://www.instagram.com/moersfestival/"
    }

    private fun SQLiteConnection.tableNames(): Set<String> =
        rows("SELECT name FROM sqlite_master WHERE type = 'table'") { getText(0) }.toSet()

    private fun <T> SQLiteConnection.rows(sql: String, read: SQLiteStatement.() -> T): List<T> =
        prepare(sql).use { statement ->
            buildList {
                while (statement.step()) {
                    add(statement.read())
                }
            }
        }
}
