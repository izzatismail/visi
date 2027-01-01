package com.izzatismail.visi

import com.izzatismail.visi.data.library.FolderSync
import com.izzatismail.visi.data.library.LibraryJson
import com.izzatismail.visi.data.library.LibraryRead
import com.izzatismail.visi.data.library.LibrarySerializer
import com.izzatismail.visi.data.library.LibraryStore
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
import com.izzatismail.visi.domain.repository.Clock
import com.izzatismail.visi.domain.repository.LibraryState
import com.izzatismail.visi.domain.repository.SaveResult
import com.izzatismail.visi.domain.rules.LibraryCheck
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.awaitCancellation
import kotlinx.coroutines.cancelAndJoin
import kotlinx.coroutines.delay
import kotlinx.coroutines.job
import kotlinx.coroutines.launch
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.io.FilterOutputStream
import java.io.IOException
import java.io.OutputStream
import java.time.Instant
import java.time.LocalDate
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/** The store, on the development machine with a stand-in for the folder sync, and on a phone with the real one. */
abstract class LibraryStoreCases {
    protected abstract val realSync: FolderSync

    /** The bytes of a file, by its path under `shared/fixtures`. */
    protected abstract fun fixture(path: String): ByteArray

    @get:Rule
    val folder = TemporaryFolder()

    private val directory by lazy { File(folder.root, "library") }
    private val file by lazy { File(directory, "library.json") }
    private val scratch by lazy { File(directory, "library.json.tmp") }
    private val photos by lazy { File(directory, "photos") }

    private var setupDone = false
    private var syncWorks = true
    private val synced = mutableListOf<String>()
    private var unsyncedSaves = 0

    // Stands for a full disk and the like: runs around the bytes of each write.
    private var onWrite: () -> Unit = {}
    private var onFlush: () -> Unit = {}

    private val scopes = mutableListOf<CoroutineScope>()

    private val clock =
        object : Clock {
            override fun now(): Instant = Instant.parse("2026-03-12T12:00:00Z")

            override fun today(): LocalDate = LocalDate.of(2026, 3, 12)
        }

    private fun faulty(output: OutputStream) =
        object : FilterOutputStream(output) {
            override fun write(
                b: ByteArray,
                off: Int,
                len: Int,
            ) {
                onWrite()
                out.write(b, off, len)
            }

            override fun flush() {
                onFlush()
                out.flush()
            }
        }

    // A new store stands for a new start of the app.
    private fun store(maxBytes: Long = StrictJson.MAX_BYTES): LibraryStore {
        close()
        val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO).also(scopes::add)
        return LibraryStore(
            directory = directory,
            scope = scope,
            clock = clock,
            setupDone = { setupDone },
            folderSync = {
                synced += it.name
                syncWorks && realSync.sync(it)
            },
            onSavedWithoutSync = { unsyncedSaves++ },
            serializer = LibrarySerializer(maxBytes, ::faulty),
        )
    }

    // DataStore allows one instance a file until its scope has ended.
    @After
    fun close() {
        runBlocking { scopes.forEach { it.coroutineContext.job.cancelAndJoin() } }
        scopes.clear()
    }

    private fun run(block: suspend CoroutineScope.() -> Unit) = runBlocking { withTimeout(30_000) { block() } }

    private val hashA = "a".repeat(64)
    private val hashB = "b".repeat(64)

    private fun photoFile(hash: String) =
        File(photos, "$hash.jpg").also {
            photos.mkdirs()
            it.writeText("sample")
        }

    private fun month(
        month: Int = 3,
        goal: String? = null,
        photo: String? = null,
        notes: List<Note> = emptyList(),
    ) = MonthEntry(
        month = CalendarMonth(2026, month),
        goal = goal?.let { Goal(it, null, null) },
        layout = Layout.SINGLE,
        photos = listOfNotNull(photo?.let { Photo("p$month", it, 10, 10, Crop(0.5, 0.5, 1.0)) }),
        picks = Picks(null, emptyList(), emptyList()),
        notes = notes,
    )

    private fun withGoal(goal: String): (Library) -> Library = { it.copy(months = listOf(month(goal = goal))) }

    private suspend fun LibraryStore.stored(): Library = (load() as LibraryState.Loaded).library

    private suspend fun LibraryStore.goal(): String? =
        stored()
            .months
            .singleOrNull()
            ?.goal
            ?.text

    @Test
    fun theFirstStartWritesAnEmptyDocument() =
        run {
            val library = store().stored()
            assertEquals(2026, library.firstYear)
            assertTrue(library.months.isEmpty())
            assertTrue(library.settings.reminders.run { midMonth && monthEnd && firstNudge })
            assertFalse(library.settings.widgetHidden)
            assertEquals(LibraryRead.Loaded(library), LibraryJson.read { file.inputStream() })
            assertEquals(listOf("library", folder.root.name), synced)
            assertFalse(scratch.exists())
        }

    @Test
    fun aSaveIsReadAfterARestart() =
        run {
            val first = store()
            val saved = first.edit(withGoal("Run")) as SaveResult.Saved
            assertEquals(
                "Run",
                saved.library.months
                    .single()
                    .goal
                    ?.text,
            )
            assertEquals(saved.library, store().stored())
        }

    @Test
    fun aMissingDocumentIsNotReplacedAfterSetupOrBesidePhotos() {
        for (case in listOf("setup", "photos")) {
            setupDone = case == "setup"
            val photo = if (case == "photos") photoFile(hashA) else null
            run {
                val store = store()
                assertEquals(case, LibraryState.Missing, store.load())
                assertEquals(case, SaveResult.Failed, store.edit(withGoal("Run")))
                assertEquals(case, 0, store.cleanUpPhotos())
                assertNull(store.backUp { "uploaded" })
                assertNull(store.export { "exported" })
                assertNull(store.importing { "imported" })
                assertFalse(case, file.exists())
                assertTrue(photo?.exists() != false)
            }
        }
    }

    @Test
    fun aDocumentThatCannotBeReadIsNeverWrittenOverAndItsPhotosStay() {
        val newer = """{"format":"visi-library","version":2}"""
        val cases =
            mapOf(
                "" to LibraryCheck.FIELDS,
                "{\"format\":\"visi-lib" to LibraryCheck.FIELDS,
                newer to LibraryCheck.VERSION,
            )
        directory.mkdirs()
        val photo = photoFile(hashA)
        for ((text, check) in cases) {
            file.writeText(text)
            run {
                val store = store()
                assertEquals(text, LibraryState.Rejected(check), store.load())
                assertEquals(text, SaveResult.Failed, store.edit(withGoal("Run")))
                assertEquals(0, store.cleanUpPhotos())
                assertNull(store.backUp { "uploaded" })
                assertEquals(text, file.readText())
                assertTrue(photo.exists())
                assertFalse(scratch.exists())
            }
        }
    }

    @Test
    fun aDocumentIsReadAgainOnRetryAndNotTakenFromMemory() =
        run {
            val store = store()
            store.edit(withGoal("Run"))
            val good = file.readBytes()
            file.writeText("{")
            assertEquals(LibraryState.Rejected(LibraryCheck.FIELDS), store.load())
            file.writeBytes(good)
            assertEquals("Run", store.goal())
        }

    @Test
    fun aSaveThatBreaksARuleIsRefusedAndNothingChanges() =
        run {
            val store = store()
            store.edit(withGoal("Run"))
            val before = file.readBytes()
            assertEquals(SaveResult.Refused(LibraryCheck.GOAL), store.edit(withGoal("a".repeat(81))))
            assertArrayEquals(before, file.readBytes())
            assertEquals("Run", store.goal())
        }

    @Test
    fun aChangeThatThrowsIsAFailedSave() =
        run {
            val store = store()
            assertEquals(SaveResult.Failed, store.edit { error("bug") })
            assertTrue(store.edit(withGoal("Run")) is SaveResult.Saved)
        }

    @Test
    fun aWriteThatFailsKeepsTheOldDocumentAndNoTemporaryFile() {
        val faults =
            mapOf<String, () -> Unit>(
                "full disk" to { onWrite = { throw IOException("No space left on device") } },
                "flush" to { onFlush = { throw IOException("flush") } },
                "out of memory" to { onWrite = { throw OutOfMemoryError() } },
                // The scratch file is written, then cannot be renamed over the document.
                "rename" to { onFlush = { directory.setWritable(false) } },
            )
        for ((name, fault) in faults) {
            run {
                val store = store()
                store.edit(withGoal("Old"))
                val before = file.readBytes()
                fault()
                assertEquals(name, SaveResult.Failed, store.edit(withGoal("New")))
                onWrite = {}
                onFlush = {}
                directory.setWritable(true)
                assertArrayEquals(name, before, file.readBytes())
                assertEquals(name, "Old", store.goal())
                // The next start removes what could not be removed at once.
                assertEquals(name, "Old", store().goal())
                assertFalse(name, scratch.exists())
            }
        }
    }

    @Test
    fun aDocumentPastTheSizeLimitIsNotCommitted() =
        run {
            val store = store(maxBytes = 1000)
            store.edit(withGoal("Old"))
            val before = file.readBytes()
            val notes = (1..20).map { Note("n$it", LocalDate.of(2026, 3, 1), "x".repeat(100), clock.now()) }
            assertEquals(SaveResult.Failed, store.edit { it.copy(months = listOf(month(notes = notes))) })
            assertArrayEquals(before, file.readBytes())
            assertFalse(scratch.exists())
        }

    @Test
    fun temporaryFilesLeftByACrashAreRemovedAtTheNextStart() =
        run {
            store().edit(withGoal("Run"))
            scratch.writeText("{\"half")
            photos.mkdirs()
            val temporary = File(photos, "$hashA.tmp").also { it.writeText("half") }
            assertEquals("Run", store().goal())
            assertFalse(scratch.exists())
            assertFalse(temporary.exists())
        }

    @Test
    fun rapidEditsAreAllKept() =
        run {
            val store = store()
            (1..40)
                .map { number ->
                    async(Dispatchers.Default) {
                        store.edit { library ->
                            val notes =
                                library.months
                                    .singleOrNull()
                                    ?.notes
                                    .orEmpty()
                            val note = Note("n$number", LocalDate.of(2026, 3, 1), "x", clock.now())
                            library.copy(months = listOf(month(notes = notes + note)))
                        }
                    }
                }.awaitAll()
            assertEquals(
                40,
                store
                    .stored()
                    .months
                    .single()
                    .notes.size,
            )
        }

    @Test
    fun aSaveGoesOnWhenItsCallerLeaves() =
        run {
            val store = store()
            store.load()
            val writing = CountDownLatch(1)
            val release = CountDownLatch(1)
            onWrite = {
                writing.countDown()
                release.await(10, TimeUnit.SECONDS)
            }
            val screen = launch(Dispatchers.Default) { store.edit(withGoal("Run")) }
            assertTrue(writing.await(10, TimeUnit.SECONDS))
            screen.cancelAndJoin()
            onWrite = {}
            release.countDown()
            assertEquals("Run", store.goal())
        }

    @Test
    fun aSaveWithoutAFolderSyncCountsAsSavedAndCleanUpWaitsForOne() =
        run {
            val store = store()
            store.load()
            val named = photoFile(hashA)
            val unnamed = photoFile(hashB)
            store.edit { it.copy(months = listOf(month(photo = hashA))) }
            syncWorks = false
            assertTrue(store.edit { it.copy(months = listOf(month(goal = "Run", photo = hashA))) } is SaveResult.Saved)
            assertEquals(1, unsyncedSaves)
            assertEquals(0, store.cleanUpPhotos())
            assertTrue(unnamed.exists())
            syncWorks = true
            assertEquals(1, store.cleanUpPhotos())
            assertTrue(named.exists())
            assertFalse(unnamed.exists())
        }

    @Test
    fun cleanUpRemovesOnlyPhotoFilesNothingNames() =
        run {
            val store = store()
            store.load()
            val other = photoFile("other")
            val unnamed = photoFile(hashB)
            assertEquals(1, store.cleanUpPhotos())
            assertFalse(unnamed.exists())
            assertTrue(other.exists())
        }

    @Test
    fun aPhotoWrittenWithoutItsDocumentLeavesAnAppThatOpens() =
        run {
            val store = store()
            var photo: File? = null
            assertThrows(IllegalStateException::class.java) {
                runBlocking {
                    store.importing<Unit> {
                        photo = photoFile(hashA)
                        error("the app stops here")
                    }
                }
            }
            val next = store()
            assertTrue(next.load() is LibraryState.Loaded)
            assertEquals(1, next.cleanUpPhotos())
            assertFalse(photo!!.exists())
        }

    @Test
    fun cleanUpDoesNotRunDuringABackupExportOrImport() =
        run {
            val store = store()
            store.load()
            val unnamed = photoFile(hashB)
            store.backUp { assertEquals(0, store.cleanUpPhotos()) }
            store.export { assertEquals(0, store.cleanUpPhotos()) }
            store.importing { assertEquals(0, store.cleanUpPhotos()) }
            store.exclusively { assertTrue(unnamed.exists()) }
            assertTrue(unnamed.exists())
            assertEquals(1, store.cleanUpPhotos())
        }

    @Test
    fun editsGoOnDuringABackupOrExportAndTheRunKeepsItsSnapshot() =
        run {
            val store = store()
            store.edit(withGoal("Before"))
            store.backUp { snapshot ->
                assertTrue(store.edit(withGoal("During a backup")) is SaveResult.Saved)
                assertEquals(
                    "Before",
                    snapshot.months
                        .single()
                        .goal
                        ?.text,
                )
            }
            store.export { assertTrue(store.edit(withGoal("During an export")) is SaveResult.Saved) }
            store.importing { assertTrue(edit(withGoal("By the import")) is SaveResult.Saved) }
            assertEquals("By the import", store.goal())
        }

    @Test
    fun aRestoreStopsABackupAndHoldsEverythingElse() =
        run {
            val store = store()
            val restored = store.stored().copy(months = listOf(month(goal = "Restored")))
            val uploading = CompletableDeferred<Unit>()
            var stopped = false
            val backup =
                async {
                    try {
                        store.backUp<Unit> {
                            uploading.complete(Unit)
                            try {
                                awaitCancellation()
                            } finally {
                                stopped = true
                            }
                        }
                        "finished"
                    } catch (_: CancellationException) {
                        "cancelled"
                    }
                }
            uploading.await()
            val done = CompletableDeferred<Unit>()
            var edit = async(start = CoroutineStart.LAZY) { store.edit(withGoal("After the restore")) }
            store.exclusively {
                assertTrue(stopped)
                edit.start()
                delay(200)
                assertFalse(edit.isCompleted)
                assertTrue(replace(restored) is SaveResult.Saved)
                done.complete(Unit)
            }
            assertEquals("cancelled", backup.await())
            assertTrue(edit.await() is SaveResult.Saved)
            assertEquals("After the restore", store.goal())
        }

    @Test
    fun aRestoreWaitsForAnExport() =
        run {
            val store = store()
            store.load()
            val exporting = CompletableDeferred<Unit>()
            val finish = CompletableDeferred<Unit>()
            var exported = false
            val export =
                launch {
                    store.export {
                        exporting.complete(Unit)
                        finish.await()
                        exported = true
                    }
                }
            exporting.await()
            val restore = async { store.exclusively { exported } }
            delay(200)
            assertFalse(restore.isCompleted)
            finish.complete(Unit)
            assertTrue(restore.await())
            export.join()
        }

    @Test
    fun aRestoreReplacesADocumentThatCannotBeReadOrIsMissing() {
        directory.mkdirs()
        for (before in listOf("{", """{"format":"visi-library","version":2}""", null)) {
            setupDone = true
            if (before == null) file.delete() else file.writeText(before)
            run {
                val store = store()
                val library =
                    LibraryJson.read {
                        fixture(
                            "library/valid/sample.json",
                        ).inputStream()
                    } as LibraryRead.Loaded
                val tooLong = library.library.copy(months = listOf(month(goal = "a".repeat(81))))
                val refused = store.exclusively { replace(tooLong) }
                assertEquals(SaveResult.Refused(LibraryCheck.GOAL), refused)
                assertEquals(before, if (file.exists()) file.readText() else null)
                assertTrue(store.exclusively { replace(library.library) } is SaveResult.Saved)
                assertEquals(library.library, store.stored())
                assertTrue(store.edit(withGoal("Run")) is SaveResult.Saved)
            }
        }
    }
}
