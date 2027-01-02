package com.izzatismail.visi

import android.os.Build
import android.util.Log
import androidx.lifecycle.Lifecycle
import androidx.test.core.app.ActivityScenario
import androidx.test.platform.app.InstrumentationRegistry
import com.izzatismail.visi.data.library.OsFilePresence
import com.izzatismail.visi.data.library.OsFolderSync
import com.izzatismail.visi.domain.model.Goal
import com.izzatismail.visi.domain.model.Layout
import com.izzatismail.visi.domain.model.MonthEntry
import com.izzatismail.visi.domain.model.Picks
import com.izzatismail.visi.domain.repository.LibraryState
import com.izzatismail.visi.domain.repository.SaveResult
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

class LibraryStoreOnDeviceTest : LibraryStoreCases() {
    override val realSync = OsFolderSync

    override val realPresence = OsFilePresence

    override fun fixture(path: String): ByteArray =
        InstrumentationRegistry
            .getInstrumentation()
            .context.assets
            .open(path)
            .use { it.readBytes() }
}

class UseCaseOnDeviceTest : UseCaseCases() {
    override val realSync = OsFolderSync

    override val realPresence = OsFilePresence
}

class AppLibraryOnDeviceTest {
    private val application
        get() = InstrumentationRegistry.getInstrumentation().targetContext.applicationContext as VisiApplication

    // ADR-003, P3: the call succeeds on this version, and how long it takes. It cannot show a power cut is survived.
    @Test
    fun aFolderCanBeSyncedAfterARename() {
        val folder = File(application.cacheDir, "sync-test").apply { mkdirs() }
        val times =
            (1..20).map { number ->
                val temporary = File(folder, "file.tmp").apply { writeText("sample $number") }
                assertTrue(temporary.renameTo(File(folder, "file")))
                val start = System.nanoTime()
                assertTrue(OsFolderSync.sync(folder))
                (System.nanoTime() - start) / 1e6
            }
        Log.i(
            "VisiSync",
            "API ${Build.VERSION.SDK_INT} folder sync ms: median ${times.sorted()[10]}, max ${times.max()}",
        )
        assertFalse(OsFolderSync.sync(File(folder, "none")))
        folder.deleteRecursively()
    }

    // ADR-003, rule 7: only ENOENT means missing.
    @Test
    fun onlyAFileThatIsNotThereIsTakenForMissing() {
        val file = File(application.cacheDir, "presence-test").apply { writeText("sample") }
        assertEquals(true, OsFilePresence.exists(file))
        assertEquals(true, OsFilePresence.exists(application.cacheDir))
        assertEquals(false, OsFilePresence.exists(File(application.cacheDir, "none")))
        // A path through a file, and a name too long for the file system: neither answer can be given.
        assertNull(OsFilePresence.exists(File(file, "inside")))
        assertNull(OsFilePresence.exists(File(application.cacheDir, "n".repeat(300))))
        file.delete()
    }

    // The app's own wiring: a return lowers a first year that lies after the phone's year.
    @Test
    fun aReturnToTheAppLowersAFirstYearThatIsAhead() {
        ActivityScenario.launch(MainActivity::class.java).use { scenario ->
            val library = application.container.library
            val year = application.container.getCurrentMonth().year

            suspend fun firstYear() = (library.load() as LibraryState.Loaded).library.firstYear
            runBlocking {
                scenario.moveToState(Lifecycle.State.CREATED)
                assertTrue(library.edit { it.copy(firstYear = year + 1, months = emptyList()) } is SaveResult.Saved)
                assertEquals(year + 1, firstYear())
                scenario.moveToState(Lifecycle.State.RESUMED)
                withTimeout(10_000) { library.state.first { (it as? LibraryState.Loaded)?.library?.firstYear == year } }
                assertEquals(year, firstYear())
            }
        }
    }

    // ADR-003, P2: a save asked for as the app goes to the background is kept.
    @Test
    fun theAppOpensItsLibraryAndSavesInTheBackground() {
        ActivityScenario.launch(MainActivity::class.java).use { scenario ->
            val library = application.container.library
            val month =
                MonthEntry(
                    month = application.container.getCurrentMonth(),
                    goal = Goal("Sample goal", null, null),
                    layout = Layout.SINGLE,
                    photos = emptyList(),
                    picks = Picks(null, emptyList(), emptyList()),
                    notes = emptyList(),
                )
            runBlocking {
                assertTrue(library.load() is LibraryState.Loaded)
                scenario.moveToState(Lifecycle.State.CREATED)
                val saved = library.edit { it.copy(firstYear = month.month.year, months = listOf(month)) }
                assertTrue(saved is SaveResult.Saved)
                assertEquals(listOf(month), (library.load() as LibraryState.Loaded).library.months)
                library.edit { it.copy(months = emptyList()) }
            }
            assertTrue(File(application.filesDir, "library/library.json").exists())
        }
    }
}
