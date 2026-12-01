package com.lambdadigamma.moersfestival.database

import androidx.sqlite.db.SupportSQLiteDatabase
import io.mockk.every
import io.mockk.mockk
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import org.junit.jupiter.api.Test
import java.io.File
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/**
 * Checks MIGRATION_9_10 against the exported Room schemas: every new or changed table is
 * created exactly as Room expects it (after dropping the old one), every removed table is
 * dropped, and the favourites in `liked_events` are not touched.
 *
 * Runs on the JVM with a recording database; there is no device in CI to run Room's
 * MigrationTestHelper against real SQLite.
 */
class Migration9To10Test {

    private val statements = mutableListOf<String>()
    private val database = mockk<SupportSQLiteDatabase>(relaxed = true) {
        every { execSQL(any<String>()) } answers { statements += firstArg<String>() }
    }

    private val version9 = tables(9)
    private val version10 = tables(10)

    @Test
    fun `creates every new or changed table as Room expects it`() {
        MIGRATION_9_10.migrate(database)

        val changed = version10.filter { (name, table) -> version9[name]?.createSql != table.createSql }
        for ((name, table) in changed) {
            val creation = statements.indexOf(table.createSql)
            assertTrue(creation >= 0, "creates $name as in 10.json")
            if (name in version9) {
                val drop = statements.indexOf("DROP TABLE IF EXISTS `$name`")
                assertTrue(drop in 0 until creation, "drops the old $name before creating it")
            }
            table.indices.forEach { index -> assertTrue(index in statements, "creates index of $name: $index") }
        }
    }

    @Test
    fun `drops removed tables`() {
        MIGRATION_9_10.migrate(database)

        for (name in version9.keys - version10.keys) {
            assertTrue("DROP TABLE IF EXISTS `$name`" in statements, "drops $name")
        }
    }

    @Test
    fun `clears the search index of the dropped events`() {
        MIGRATION_9_10.migrate(database)

        val drop = statements.indexOf("DROP TABLE IF EXISTS `event_search_index`")
        assertTrue(drop in 0 until statements.indexOf(version10.getValue("event_search_index").createSql))
    }

    @Test
    fun `keeps the favourites`() {
        MIGRATION_9_10.migrate(database)

        assertEquals(version9.getValue("liked_events"), version10.getValue("liked_events"))
        assertTrue(statements.none { "liked_events" in it })
    }

    private data class Table(val createSql: String, val indices: List<String>)

    private fun tables(version: Int): Map<String, Table> {
        val file = File("schemas/com.lambdadigamma.moersfestival.database.AppDatabase/$version.json")
        val schema = Json.parseToJsonElement(file.readText()).jsonObject
        return schema.getValue("database").jsonObject.getValue("entities").jsonArray.associate { element ->
            val entity = element.jsonObject
            val name = entity.string("tableName")
            name to Table(
                createSql = entity.string("createSql").replace("\${TABLE_NAME}", name),
                indices = entity["indices"]?.jsonArray.orEmpty().map {
                    it.jsonObject.string("createSql").replace("\${TABLE_NAME}", name)
                },
            )
        }
    }

    private fun JsonObject.string(key: String) = getValue(key).jsonPrimitive.content
}
