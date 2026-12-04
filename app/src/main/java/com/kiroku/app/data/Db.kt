package com.kiroku.app.data

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import com.kiroku.app.model.CheckIn
import com.kiroku.app.model.Mood
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import java.time.LocalDate
import java.time.format.DateTimeFormatter

object Db {
    private const val NAME = "kiroku.db"
    private const val VERSION = 1

    private lateinit var helper: Helper
    private val _tick = MutableStateFlow(0L)
    val tick: StateFlow<Long> = _tick.asStateFlow()

    private fun bump() { _tick.value = _tick.value + 1 }

    fun init(context: Context) {
        if (::helper.isInitialized) return
        helper = Helper(context.applicationContext)
        // Ensure DB is created/migrated on init.
        helper.writableDatabase
    }

    private fun db(): SQLiteDatabase = helper.writableDatabase

    private val dayFmt: DateTimeFormatter = DateTimeFormatter.ISO_LOCAL_DATE
    fun dayKey(date: LocalDate = LocalDate.now()): String = date.format(dayFmt)

    fun addCheckIn(text: String, mood: Mood?) {
        val now = System.currentTimeMillis()
        val values = ContentValues().apply {
            put("text", text.trim())
            put("mood", mood?.key)
            put("created_at", now)
            put("day", dayKey())
        }
        db().insert("checkins", null, values)
        bump()
    }

    fun updateCheckIn(id: Long, text: String, mood: Mood?) {
        val values = ContentValues().apply {
            put("text", text.trim())
            put("mood", mood?.key)
        }
        db().update("checkins", values, "id = ?", arrayOf(id.toString()))
        bump()
    }

    fun deleteCheckIn(id: Long) {
        db().delete("checkins", "id = ?", arrayOf(id.toString()))
        bump()
    }

    fun getCheckIn(id: Long): CheckIn? = query(
        "SELECT id, text, mood, created_at, day FROM checkins WHERE id = ? LIMIT 1",
        arrayOf(id.toString())
    ).firstOrNull()

    fun getDay(day: String): List<CheckIn> = query(
        "SELECT id, text, mood, created_at, day FROM checkins WHERE day = ? ORDER BY created_at ASC",
        arrayOf(day)
    )

    fun getAll(): List<CheckIn> = query(
        "SELECT id, text, mood, created_at, day FROM checkins ORDER BY created_at ASC",
        emptyArray()
    )

    private fun query(sql: String, args: Array<String>): List<CheckIn> {
        val out = mutableListOf<CheckIn>()
        db().rawQuery(sql, args).use { c ->
            val idIdx = c.getColumnIndexOrThrow("id")
            val textIdx = c.getColumnIndexOrThrow("text")
            val moodIdx = c.getColumnIndexOrThrow("mood")
            val createdIdx = c.getColumnIndexOrThrow("created_at")
            val dayIdx = c.getColumnIndexOrThrow("day")
            while (c.moveToNext()) {
                out.add(
                    CheckIn(
                        id = c.getLong(idIdx),
                        text = c.getString(textIdx),
                        mood = Mood.fromKey(if (c.isNull(moodIdx)) null else c.getString(moodIdx)),
                        createdAt = c.getLong(createdIdx),
                        day = c.getString(dayIdx),
                    )
                )
            }
        }
        return out
    }

    fun getSetting(key: String): String? {
        db().rawQuery("SELECT value FROM settings WHERE key = ?", arrayOf(key)).use { c ->
            return if (c.moveToFirst()) c.getString(0) else null
        }
    }

    fun setSetting(key: String, value: String) {
        val values = ContentValues().apply {
            put("key", key)
            put("value", value)
        }
        db().insertWithOnConflict("settings", null, values, SQLiteDatabase.CONFLICT_REPLACE)
        bump()
    }

    private class Helper(context: Context) : SQLiteOpenHelper(context, NAME, null, VERSION) {
        override fun onCreate(db: SQLiteDatabase) {
            db.execSQL(
                """
                CREATE TABLE IF NOT EXISTS checkins (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    text TEXT NOT NULL,
                    mood TEXT,
                    created_at INTEGER NOT NULL,
                    day TEXT NOT NULL
                )
                """.trimIndent()
            )
            db.execSQL("CREATE INDEX IF NOT EXISTS idx_checkins_day ON checkins(day)")
            db.execSQL("CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT)")
            db.execSQL("PRAGMA user_version = $VERSION")
        }

        override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
            // Future migrations go here, guarded by oldVersion checks. Never drop user data.
            var v = oldVersion
            if (v < 1) {
                onCreate(db)
                v = 1
            }
            db.execSQL("PRAGMA user_version = $newVersion")
        }
    }
}
