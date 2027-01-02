package com.izzatismail.visi

import android.os.Build
import android.util.Log
import androidx.test.platform.app.InstrumentationRegistry
import com.izzatismail.visi.data.library.LibraryJson
import com.izzatismail.visi.data.library.LibraryRead
import com.izzatismail.visi.data.library.LibraryStore
import com.izzatismail.visi.data.library.OsFolderSync
import com.izzatismail.visi.data.library.StrictJson
import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.model.Crop
import com.izzatismail.visi.domain.model.Goal
import com.izzatismail.visi.domain.model.Layout
import com.izzatismail.visi.domain.model.Library
import com.izzatismail.visi.domain.model.MonthEntry
import com.izzatismail.visi.domain.model.Note
import com.izzatismail.visi.domain.model.Photo
import com.izzatismail.visi.domain.model.Picks
import com.izzatismail.visi.domain.model.ReminderSettings
import com.izzatismail.visi.domain.model.Settings
import com.izzatismail.visi.domain.repository.Clock
import com.izzatismail.visi.domain.repository.LibraryState
import com.izzatismail.visi.domain.repository.SaveResult
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancelAndJoin
import kotlinx.coroutines.job
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.security.DigestInputStream
import java.security.MessageDigest
import java.time.Duration
import java.time.Instant
import java.time.LocalDate
import java.time.LocalTime
import java.time.YearMonth

/**
 * Large documents on a phone (plan, P1 and P6). A document near the 32 MB limit is restored and then edited: it is
 * saved, or it fails cleanly and the stored document is as it was. Which of the two happens depends on the memory
 * the phone gives the app. Save times are logged under `VisiP6`; this is a debug build, so they are not the P6
 * figures (DEVELOPMENT.md says how those were taken).
 */
class LibraryLimitOnDeviceTest {
    private val root =
        File(InstrumentationRegistry.getInstrumentation().targetContext.cacheDir, "limit-test").apply {
            deleteRecursively()
            mkdirs()
        }
    private val directory = File(root, "library")
    private val file = File(directory, "library.json")
    private var scope: CoroutineScope? = null

    // A new store stands for a new start of the app.
    private fun store(): LibraryStore {
        end()
        val next = CoroutineScope(SupervisorJob() + Dispatchers.IO).also { scope = it }
        val clock =
            object : Clock {
                override fun now(): Instant = Instant.parse("2026-03-12T12:00:00Z")

                override fun today(): LocalDate = LocalDate.of(2026, 3, 12)

                override fun untilTomorrow(): Duration = Duration.ofHours(12)
            }
        return LibraryStore(directory, next, clock, { false }, OsFolderSync, {})
    }

    private fun end() = runBlocking { scope?.coroutineContext?.job?.cancelAndJoin() }

    @After
    fun tearDown() {
        end()
        root.deleteRecursively()
    }

    // 20 years, every month with a goal and 9 photos. All notes share one text, so that building this takes little
    // memory; reading it back gives each note its own.
    private fun library(notesAMonth: Int): Library {
        val text = "\uD83C\uDFC3".repeat(500)
        val months =
            (0 until 240).map { index ->
                val month = YearMonth.of(2026, 1).plusMonths(index.toLong())
                val photos =
                    (0 until 9).map {
                        Photo("p$index-$it", "%064x".format(index * 9 + it), 2048, 1536, Crop(0.5, 0.5, 1.0))
                    }
                MonthEntry(
                    month = CalendarMonth(month.year, month.monthValue),
                    goal = Goal("Sample goal", null, null),
                    layout = Layout.GRID3,
                    photos = photos,
                    picks = Picks(photos[0].id, photos.take(4).map { it.id }, photos.take(8).map { it.id }),
                    notes =
                        (0 until notesAMonth).map {
                            val day = month.atDay(it % month.lengthOfMonth() + 1)
                            Note("n$index-$it", day, text, Instant.parse("2026-03-12T12:00:00Z"))
                        },
                )
            }
        val settings = Settings(ReminderSettings(true, true, true, LocalTime.of(20, 0)), widgetHidden = false)
        return Library(2026, settings, months)
    }

    private fun digest(): ByteArray {
        val digest = MessageDigest.getInstance("SHA-256")
        DigestInputStream(file.inputStream(), digest).use { input ->
            val buffer = ByteArray(64 * 1024)
            while (input.read(buffer) >= 0) Unit
        }
        return digest.digest()
    }

    private fun log(message: String) {
        Log.i("VisiP6", "API ${Build.VERSION.SDK_INT}: $message")
    }

    private fun toggled(library: Library) =
        library.copy(settings = library.settings.copy(widgetHidden = !library.settings.widgetHidden))

    // The middle of five saves, in milliseconds. Null when they fail, which then leaves the document as it was.
    private suspend fun timedSaves(store: LibraryStore): Double? {
        val times =
            (1..5).map {
                val before = digest()
                val start = System.nanoTime()
                val result = store.edit(::toggled)
                if (result !is SaveResult.Saved) {
                    assertEquals(SaveResult.Failed, result)
                    assertArrayEquals(before, digest())
                    return null
                }
                (System.nanoTime() - start) / 1e6
            }
        return times.sorted()[2]
    }

    // Writes the sample beside the store, reads it as an import would, restores it, edits, restarts and edits again.
    // False when this phone had too little memory somewhere on the way.
    private suspend fun restoreThenEdit(
        name: String,
        notesAMonth: Int,
    ): Boolean {
        val staged = File(root, "$name.json")
        staged.outputStream().use { LibraryJson.write(library(notesAMonth), it) }
        assertTrue(staged.length() <= StrictJson.MAX_BYTES)
        log("$name is ${staged.length()} bytes")
        val restored =
            try {
                (LibraryJson.read { staged.inputStream() } as LibraryRead.Loaded).library
            } catch (_: OutOfMemoryError) {
                log("$name: not enough memory to read it for a restore")
                return false
            }
        var store = store()
        assertTrue(store.load() is LibraryState.Loaded)
        val before = digest()
        val replaced = store.exclusively { replace(restored) }
        if (replaced !is SaveResult.Saved) {
            assertEquals(SaveResult.Failed, replaced)
            assertArrayEquals(before, digest())
            log("$name: the restore failed and the old document stayed")
            return false
        }
        val afterRestore = timedSaves(store)
        log("$name: save after the restore ms $afterRestore")
        store = store()
        val state = store.load()
        if (state !is LibraryState.Loaded) {
            assertEquals(LibraryState.ReadFailed, state)
            val kept = digest()
            // A later attempt may find the memory; if not, nothing is written.
            val result = store.edit(::toggled)
            if (result !is SaveResult.Saved) {
                assertEquals(SaveResult.Failed, result)
                assertArrayEquals(kept, digest())
            }
            log(
                "$name: not enough memory to load it after a restart; the next save gave ${result !is SaveResult.Failed}",
            )
            return false
        }
        val afterRestart = timedSaves(store)
        log("$name: save after a restart ms $afterRestart")
        return afterRestore != null && afterRestart != null
    }

    @Test
    fun theExpectedDocumentIsRestoredAndEdited() = runBlocking { assertTrue(restoreThenEdit("expected", 4)) }

    @Test
    fun theWorstCaseDocumentIsRestoredAndEdited() = runBlocking { assertTrue(restoreThenEdit("worst", 30)) }

    @Test
    fun aDocumentNearTheLimitIsSavedOrFailsCleanly() =
        runBlocking {
            restoreThenEdit("nearLimit", 62)
            Unit
        }
}
