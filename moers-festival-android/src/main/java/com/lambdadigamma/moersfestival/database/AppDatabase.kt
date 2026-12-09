package com.lambdadigamma.moersfestival.database

import androidx.room.AutoMigration
import androidx.room.Database
import androidx.room.RoomDatabase
import androidx.room.TypeConverters
import androidx.room.migration.Migration
import androidx.sqlite.SQLiteConnection
import androidx.sqlite.db.SupportSQLiteDatabase
import androidx.sqlite.execSQL
import com.lambdadigamma.core.Converters
import com.lambdadigamma.events.data.local.EventCached
import com.lambdadigamma.events.data.local.EventDao
import com.lambdadigamma.events.data.local.EventSearchIndexCached
import com.lambdadigamma.events.data.local.LikedEventCached
import com.lambdadigamma.events.data.local.VenueCached
import com.lambdadigamma.news.data.local.NewsBlockCached
import com.lambdadigamma.news.data.local.NewsBlockPostCached
import com.lambdadigamma.news.data.local.NewsDao
import com.lambdadigamma.news.data.local.NewsPostCached

private const val DATABASE_VERSION = 11

// Migration from 1 to 2, Room 2.1.0.
val MIGRATION_1_2 = object : Migration(1, 2) {
    override fun migrate(db: SupportSQLiteDatabase) {
        db.execSQL(
            "ALTER TABLE events DROP COLUMN extras"
        )
        db.execSQL(
            "ALTER TABLE events ADD COLUMN extras TEXT"
        )
    }
}

// Migration from 6 to 7 - Remove RocketCached table as basic-feature module is removed
val MIGRATION_6_7 = object : Migration(6, 7) {
    override fun migrate(db: SupportSQLiteDatabase) {
        db.execSQL("DROP TABLE IF EXISTS RocketCached")
    }
}

val MIGRATION_7_8 = object : Migration(7, 8) {
    override fun migrate(db: SupportSQLiteDatabase) {
        db.execSQL("ALTER TABLE events ADD COLUMN collection TEXT")
    }
}

val MIGRATION_8_9 = object : Migration(8, 9) {
    override fun migrate(db: SupportSQLiteDatabase) {
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS `event_search_index` (
                `eventId` INTEGER NOT NULL,
                `normalizedName` TEXT NOT NULL,
                `normalizedArtists` TEXT NOT NULL,
                `normalizedPlaceName` TEXT NOT NULL,
                PRIMARY KEY(`eventId`),
                FOREIGN KEY(`eventId`) REFERENCES `events`(`id`)
                    ON UPDATE NO ACTION ON DELETE CASCADE
            )
            """.trimIndent()
        )
        db.execSQL(
            "CREATE INDEX IF NOT EXISTS `index_event_search_index_normalizedName` " +
                "ON `event_search_index` (`normalizedName`)"
        )
        db.execSQL(
            "CREATE INDEX IF NOT EXISTS `index_event_search_index_normalizedArtists` " +
                "ON `event_search_index` (`normalizedArtists`)"
        )
        db.execSQL(
            "CREATE INDEX IF NOT EXISTS `index_event_search_index_normalizedPlaceName` " +
                "ON `event_search_index` (`normalizedPlaceName`)"
        )
    }
}

/**
 * Version 10 reads the festival API v2. The cached content tables are rebuilt and refilled on
 * the next refresh; `liked_events` (the user's favourites, keyed by the unchanged event ids)
 * is left untouched.
 *
 * It runs on a [SQLiteConnection], which Room hands over both on the device and with the bundled
 * driver of the JVM migration tests.
 */
val MIGRATION_9_10 = object : Migration(9, 10) {
    override fun migrate(connection: SQLiteConnection) {
        listOf("event_search_index", "events", "places", "pages", "page_blocks", "favorite_events", "posts")
            .forEach { table -> connection.execSQL("DROP TABLE IF EXISTS `$table`") }
        connection.execSQL(
            "CREATE TABLE IF NOT EXISTS `events` (`id` INTEGER NOT NULL, `title` TEXT NOT NULL, " +
                "`startDate` INTEGER, `endDate` INTEGER, `scheduleDisplay` TEXT NOT NULL, `isOpenEnd` INTEGER NOT NULL, " +
                "`artists` TEXT NOT NULL, `venueId` INTEGER, `image` TEXT, `url` TEXT, `body` TEXT NOT NULL, " +
                "PRIMARY KEY(`id`))"
        )
        connection.execSQL(
            "CREATE TABLE IF NOT EXISTS `venues` (`id` INTEGER NOT NULL, `name` TEXT NOT NULL, `streetName` TEXT, " +
                "`streetNumber` TEXT, `addressAddition` TEXT, `postalCode` TEXT, `postalTown` TEXT, " +
                "`latitude` REAL NOT NULL, `longitude` REAL NOT NULL, `image` TEXT, PRIMARY KEY(`id`))"
        )
        connection.execSQL(
            "CREATE TABLE IF NOT EXISTS `event_search_index` (`eventId` INTEGER NOT NULL, " +
                "`normalizedName` TEXT NOT NULL, `normalizedArtists` TEXT NOT NULL, `normalizedPlaceName` TEXT NOT NULL, " +
                "PRIMARY KEY(`eventId`), FOREIGN KEY(`eventId`) REFERENCES `events`(`id`) " +
                "ON UPDATE NO ACTION ON DELETE CASCADE )"
        )
        listOf("normalizedName", "normalizedArtists", "normalizedPlaceName").forEach { column ->
            connection.execSQL(
                "CREATE INDEX IF NOT EXISTS `index_event_search_index_$column` ON `event_search_index` (`$column`)"
            )
        }
        connection.execSQL(
            "CREATE TABLE IF NOT EXISTS `news_posts` (`id` INTEGER NOT NULL, `kind` TEXT NOT NULL, " +
                "`title` TEXT NOT NULL, `summary` TEXT, `publishedAt` INTEGER, `image` TEXT, `video` TEXT, " +
                "`url` TEXT NOT NULL, `body` TEXT, PRIMARY KEY(`id`))"
        )
        connection.execSQL(
            "CREATE TABLE IF NOT EXISTS `news_sections` (`id` TEXT NOT NULL, `position` INTEGER NOT NULL, " +
                "`layout` TEXT NOT NULL, `title` TEXT, `linkTitle` TEXT, `linkUrl` TEXT, PRIMARY KEY(`id`))"
        )
        connection.execSQL(
            "CREATE TABLE IF NOT EXISTS `news_section_posts` (`sectionId` TEXT NOT NULL, `postId` INTEGER NOT NULL, " +
                "`position` INTEGER NOT NULL, PRIMARY KEY(`sectionId`, `postId`), " +
                "FOREIGN KEY(`sectionId`) REFERENCES `news_sections`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE , " +
                "FOREIGN KEY(`postId`) REFERENCES `news_posts`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE )"
        )
        connection.execSQL(
            "CREATE INDEX IF NOT EXISTS `index_news_section_posts_postId` ON `news_section_posts` (`postId`)"
        )
    }
}

/**
 * Version 11 stores the news tab as the blocks of a page: `news_sections` becomes `news_blocks`
 * (sections, texts and banners) and `news_section_posts` becomes `news_block_posts`. The stored
 * sections and their posts are copied, so the tab still shows them before its first refresh.
 */
val MIGRATION_10_11 = object : Migration(10, 11) {
    override fun migrate(connection: SQLiteConnection) {
        connection.execSQL(
            "CREATE TABLE IF NOT EXISTS `news_blocks` (`id` TEXT NOT NULL, `position` INTEGER NOT NULL, " +
                "`type` TEXT NOT NULL, `title` TEXT, `layout` TEXT, `linkTitle` TEXT, `linkUrl` TEXT, `text` TEXT, " +
                "`image` TEXT, `subtitle` TEXT, `url` TEXT, `pageId` TEXT, `pageTitle` TEXT, PRIMARY KEY(`id`))"
        )
        connection.execSQL(
            "INSERT INTO `news_blocks` (`id`, `position`, `type`, `title`, `layout`, `linkTitle`, `linkUrl`) " +
                "SELECT `id`, `position`, 'Section', `title`, `layout`, `linkTitle`, `linkUrl` FROM `news_sections`"
        )
        connection.execSQL(
            "CREATE TABLE IF NOT EXISTS `news_block_posts` (`blockId` TEXT NOT NULL, `postId` INTEGER NOT NULL, " +
                "`position` INTEGER NOT NULL, PRIMARY KEY(`blockId`, `postId`), " +
                "FOREIGN KEY(`blockId`) REFERENCES `news_blocks`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE , " +
                "FOREIGN KEY(`postId`) REFERENCES `news_posts`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE )"
        )
        connection.execSQL(
            "INSERT INTO `news_block_posts` (`blockId`, `postId`, `position`) " +
                "SELECT `sectionId`, `postId`, `position` FROM `news_section_posts`"
        )
        connection.execSQL(
            "CREATE INDEX IF NOT EXISTS `index_news_block_posts_postId` ON `news_block_posts` (`postId`)"
        )
        connection.execSQL("DROP TABLE IF EXISTS `news_section_posts`")
        connection.execSQL("DROP TABLE IF EXISTS `news_sections`")
    }
}

/** The hand-written migrations, in order; the others are auto-migrations of [AppDatabase]. */
internal val ALL_MIGRATIONS: Array<Migration> = arrayOf(
    MIGRATION_1_2,
    MIGRATION_6_7,
    MIGRATION_7_8,
    MIGRATION_8_9,
    MIGRATION_9_10,
    MIGRATION_10_11,
)

@TypeConverters(
    Converters::class,
)
@Database(
    entities = [
        EventCached::class,
        EventSearchIndexCached::class,
        LikedEventCached::class,
        VenueCached::class,
        NewsPostCached::class,
        NewsBlockCached::class,
        NewsBlockPostCached::class,
   ],
    version = DATABASE_VERSION,
    autoMigrations = [
        AutoMigration(from = 2, to = 3),
        AutoMigration(from = 3, to = 4),
        AutoMigration(from = 4, to = 5),
        AutoMigration(from = 5, to = 6),
    ]
)
abstract class AppDatabase : RoomDatabase() {
    abstract fun eventDao(): EventDao

    abstract fun newsDao(): NewsDao
}
