package com.izzatismail.visi

import com.izzatismail.visi.data.library.ExclusiveSession
import com.izzatismail.visi.data.library.FilePresence
import com.izzatismail.visi.data.library.FolderSync
import com.izzatismail.visi.data.library.ImportSession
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
import kotlinx.coroutines.Deferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.awaitCancellation
import kotlinx.coroutines.cancelAndJoin
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.job
import kotlinx.coroutines.launch
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeout
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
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
import java.io.RandomAccessFile
import java.time.Duration
import java.time.Instant
import java.time.LocalDate
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/** The store, on the development machine with a stand-in for the folder sync, and on a phone with the real one. */
abstract class LibraryStoreCases {
    protected abstract val realSync: FolderSync

    protected abstract val realPresence: FilePresence

    // Stands for a storage error: the files the system cannot tell about.
    private var cannotTell: (File) -> Boolean = { false }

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

    // Runs before each full read of the document, which a save of unchanged bytes does not need.
    private var onFullRead: () -> Unit = {}
    private var fullReads = 0

    private val scopes = mutableListOf<CoroutineScope>()

    private val clock =
        object : Clock {
            override fun now(): Instant = Instant.parse("2026-03-12T12:00:00Z")

            override fun today(): LocalDate = LocalDate.of(2026, 3, 12)

            override fun untilTomorrow(): Duration = Duration.ofHours(12)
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
            serializer =
                LibrarySerializer(maxBytes, ::faulty) {
                    fullReads++
                    onFullRead()
                },
            presence = { if (cannotTell(it)) null else realPresence.exists(it) },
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

    // Runs [block] while a session of the given kind is open, from outside that session.
    private suspend fun CoroutineScope.during(
        open: suspend (suspend () -> Unit) -> Unit,
        block: suspend () -> Unit,
    ) {
        val opened = CompletableDeferred<Unit>()
        val close = CompletableDeferred<Unit>()
        val session =
            launch {
                open {
                    opened.complete(Unit)
                    close.await()
                }
            }
        opened.await()
        block()
        close.complete(Unit)
        session.join()
    }

    private fun sessions(store: LibraryStore): Map<String, suspend (suspend () -> Unit) -> Unit> =
        mapOf(
            "backup" to { body -> store.backUp { body() } },
            "export" to { body -> store.export { body() } },
            "import" to { body -> store.importing { body() } },
        )

    @Test
    fun cleanUpDoesNotRunDuringABackupExportOrImport() =
        run {
            val store = store()
            store.load()
            val unnamed = photoFile(hashB)
            for ((name, open) in sessions(store)) {
                during(open) { assertEquals(name, 0, store.cleanUpPhotos()) }
            }
            assertTrue(unnamed.exists())
            assertEquals(1, store.cleanUpPhotos())
        }

    @Test
    fun editsGoOnDuringABackupOrExportAndTheRunKeepsItsSnapshot() =
        run {
            val store = store()
            store.edit(withGoal("Before"))
            val snapshot = CompletableDeferred<Library>()
            during({ body ->
                store.backUp {
                    snapshot.complete(it)
                    body()
                }
            }) {
                assertTrue(store.edit(withGoal("During a backup")) is SaveResult.Saved)
            }
            assertEquals(
                "Before",
                snapshot
                    .await()
                    .months
                    .single()
                    .goal
                    ?.text,
            )
            during({ body -> store.export { body() } }) {
                assertTrue(store.edit(withGoal("During an export")) is SaveResult.Saved)
            }
            store.importing { assertTrue(edit(withGoal("By the import")) is SaveResult.Saved) }
            assertEquals("By the import", store.goal())
        }

    @Test
    fun enteringTheStoreAgainFromASessionFailsAtOnce() =
        run {
            val store = store()
            store.load()
            val calls =
                mapOf<String, suspend () -> Unit>(
                    "load" to { store.load() },
                    "edit" to { store.edit(withGoal("Run")) },
                    "clean-up" to { store.cleanUpPhotos() },
                    "backup" to { store.backUp { } },
                    "export" to { store.export { } },
                    "import" to { store.importing { } },
                    "exclusive" to { store.exclusively { } },
                    // A coroutine started inside is still inside.
                    "child" to { coroutineScope { async { store.load() }.await() } },
                )
            val inside =
                sessions(store) + ("restore" to { body: suspend () -> Unit -> store.exclusively { body() } })
            for ((kind, open) in inside) {
                for ((name, call) in calls) {
                    var failure: Throwable? = null
                    open { failure = runCatching { call() }.exceptionOrNull() }
                    assertTrue("$name inside $kind: $failure", failure is IllegalStateException)
                }
            }
            // Nothing is left held.
            assertTrue(store.edit(withGoal("Run")) is SaveResult.Saved)
        }

    @Test
    fun aCancelledBackupStaysASessionUntilItsWorkHasEnded() =
        run {
            val store = store()
            store.load()
            val unnamed = photoFile(hashB)
            val working = CompletableDeferred<Unit>()
            val finish = CompletableDeferred<Unit>()
            var finished = false
            val caller =
                launch {
                    store.backUp {
                        // Work that does not stop when asked to.
                        withContext(NonCancellable) {
                            working.complete(Unit)
                            finish.await()
                            finished = true
                        }
                    }
                }
            working.await()
            caller.cancel()
            delay(100)
            assertEquals(0, store.cleanUpPhotos())
            assertTrue(unnamed.exists())
            val restore = async { store.exclusively { finished } }
            delay(200)
            assertFalse(restore.isCompleted)
            finish.complete(Unit)
            assertTrue(restore.await())
            assertEquals(1, store.cleanUpPhotos())
        }

    @Test
    fun cleanUpWaitsForARestoreAndThenKeepsWhatItNames() =
        run {
            val store = store()
            val restored = store.stored().copy(months = listOf(month(photo = hashA)))
            val named = photoFile(hashA)
            val unnamed = photoFile(hashB)
            val cleanUp = async(start = CoroutineStart.LAZY) { store.cleanUpPhotos() }
            store.exclusively {
                cleanUp.start()
                delay(200)
                assertFalse(cleanUp.isCompleted)
                assertTrue(replace(restored) is SaveResult.Saved)
            }
            assertEquals(1, cleanUp.await())
            assertTrue(named.exists())
            assertFalse(unnamed.exists())
        }

    @Test
    fun aPhotoFolderThatCannotBeListedIsNotTakenForAnEmptyOne() {
        photos.mkdirs()
        photos.setReadable(false)
        try {
            run {
                val store = store()
                assertEquals(LibraryState.ReadFailed, store.load())
                assertEquals(SaveResult.Failed, store.edit(withGoal("Run")))
                assertEquals(0, store.cleanUpPhotos())
                assertFalse(file.exists())
            }
        } finally {
            photos.setReadable(true)
        }
    }

    @Test
    fun aRestoreReplacesADocumentTooLargeForTheMemoryOrNotReadable() {
        for (case in listOf("out of memory", "read error", "too large")) {
            run {
                val library = store().stored().copy(months = listOf(month(goal = "Restored")))
                store().edit(withGoal("Old".repeat(20)))
                val store = store()
                when (case) {
                    // Past the format's limit without holding that much in memory.
                    "too large" -> RandomAccessFile(file, "rw").use { it.setLength(StrictJson.MAX_BYTES + 1) }

                    "out of memory" -> onFullRead = { throw OutOfMemoryError() }

                    "read error" -> onFullRead = { throw IOException("Input/output error") }
                }
                val unread =
                    if (case == "too large") LibraryState.Rejected(LibraryCheck.SIZE) else LibraryState.ReadFailed
                assertEquals(case, unread, store.load())
                assertEquals(case, SaveResult.Failed, store.edit(withGoal("Edit")))
                assertTrue(case, store.exclusively { replace(library) } is SaveResult.Saved)
                onFullRead = {}
                assertEquals(case, library, store.stored())
                assertTrue(case, store.edit(withGoal("After")) is SaveResult.Saved)
            }
        }
    }

    // A limit, not a wish: DataStore opens the file before the serializer can say it need not be read.
    @Test
    fun aDocumentThatCannotEvenBeOpenedIsLeftAsItIs() =
        run {
            val library = store().stored()
            val before = file.readBytes()
            file.setReadable(false)
            try {
                val store = store()
                assertEquals(LibraryState.ReadFailed, store.load())
                assertEquals(SaveResult.Failed, store.exclusively { replace(library) })
            } finally {
                file.setReadable(true)
            }
            assertArrayEquals(before, file.readBytes())
        }

    @Test
    fun aSaveDoesNotDecodeBytesItAlreadyKnowsAndALoadAlwaysDoes() =
        run {
            store().edit(withGoal("Run"))
            val store = store()
            fullReads = 0
            // The first read of a process is a full one.
            store.edit(withGoal("One"))
            assertEquals(1, fullReads)
            store.edit(withGoal("Two"))
            store.edit(withGoal("Three"))
            assertEquals(1, fullReads)
            assertEquals("Three", store.goal())
            store.load()
            assertEquals(3, fullReads)
            store.export { }
            assertEquals(4, fullReads)
            store.importing { edit(withGoal("Four")) }
            assertEquals(5, fullReads)
        }

    // The file goes between the store seeing it and DataStore's second read, which then gives no document.
    @Test
    fun aDocumentThatWasThereIsNeverReplacedByAnEmptyOne() =
        run {
            store().edit(withGoal("Run"))
            val store = store()
            onFullRead = { assertTrue(file.delete()) }
            assertEquals(LibraryState.ReadFailed, store.load())
            assertFalse(file.exists())
        }

    // DataStore reads twice in the first operation of a process; only one copy is decoded.
    @Test
    fun theFirstLoadOfAProcessDecodesTheDocumentOnce() =
        run {
            store().edit(withGoal("Run"))
            val store = store()
            fullReads = 0
            store.load()
            assertEquals(1, fullReads)
            store.load()
            assertEquals(2, fullReads)
        }

    @Test
    fun aFileChangedBetweenSavesIsReadInFullEvenAtTheSameSizeAndTime() =
        run {
            val store = store()
            store.edit(withGoal("Run"))
            val time = file.lastModified()

            fun change(
                old: String,
                new: String,
            ) {
                val size = file.length()
                file.writeText(file.readText().replace(old, new))
                assertEquals(size, file.length())
                file.setLastModified(time)
            }

            change("\"Run\"", "\"Sun\"")
            fullReads = 0
            val saved = store.edit { it.copy(settings = it.settings.copy(widgetHidden = true)) } as SaveResult.Saved
            assertEquals(1, fullReads)
            assertEquals(
                "Sun",
                saved.library.months
                    .single()
                    .goal
                    ?.text,
            )

            change("\"months\"", "\"mouths\"")
            val damaged = file.readText()
            assertEquals(SaveResult.Failed, store.edit(withGoal("Lost")))
            assertEquals(damaged, file.readText())
        }

    @Test
    fun whatASaveKeepsInMemoryIsWhatAFullReadGives() {
        val accepted =
            Json
                .parseToJsonElement(fixture("library/cases.json").decodeToString())
                .jsonObject
                .getValue("cases")
                .jsonArray
                .map { it.jsonObject }
                .filter { "check" !in it }
                .map { it.getValue("file").jsonPrimitive.content }
        assertTrue(accepted.size > 10)
        run {
            val store = store()
            for (name in accepted) {
                val bytes = fixture("library/$name")
                val library = (LibraryJson.read { bytes.inputStream() } as LibraryRead.Loaded).library
                assertTrue(name, store.exclusively { replace(library) } is SaveResult.Saved)
                fullReads = 0
                val kept = (store.edit { it } as SaveResult.Saved).library
                assertEquals(name, 0, fullReads)
                assertEquals(name, LibraryRead.Loaded(kept), LibraryJson.read { file.inputStream() })
                assertEquals(name, library, kept)
            }
        }
    }

    @Test
    fun whatTheStoreKeepsCannotBeChangedFromOutside() =
        run {
            val store = store()
            val picks = mutableListOf("p3")
            val months = mutableListOf(month(photo = hashA).copy(picks = Picks(null, picks, picks)))
            val saved = (store.edit { it.copy(months = months) } as SaveResult.Saved).library
            picks.add("not a photo")
            months.clear()
            assertEquals(
                listOf("p3"),
                saved.months
                    .single()
                    .picks.grid2,
            )
            val kept = store.stored()
            for (list in listOf(kept.months, kept.months[0].photos, kept.months[0].picks.grid2, kept.months[0].notes)) {
                assertThrows(UnsupportedOperationException::class.java) { (list as MutableList<*>).clear() }
            }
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
    fun aFileThatCannotBeLookedAtIsNeverTakenForAMissingOne() =
        run {
            // With no document: it must not be made.
            for (unknown in listOf(file, photos)) {
                cannotTell = { it == unknown }
                val store = store()
                assertEquals(unknown.name, LibraryState.ReadFailed, store.load())
                assertEquals(unknown.name, SaveResult.Failed, store.edit(withGoal("New")))
                assertFalse(unknown.name, file.exists())
            }
            // With one: it is left as it is.
            cannotTell = { false }
            store().edit(withGoal("Kept"))
            val before = file.readBytes()
            cannotTell = { it == file }
            val store = store()
            assertEquals(LibraryState.ReadFailed, store.load())
            assertEquals(SaveResult.Failed, store.edit(withGoal("New")))
            assertArrayEquals(before, file.readBytes())
            cannotTell = { false }
            assertEquals("Kept", store.goal())
        }

    @Test
    fun aRestoreCancelledWhileItWaitsLeavesTheDocumentAlone() =
        run {
            val store = store()
            val library = store.stored().copy(months = listOf(month(goal = "Restored")))
            val before = file.readBytes()
            for (name in listOf("export", "import")) {
                var ran = false
                during(checkNotNull(sessions(store)[name])) {
                    val restore =
                        launch {
                            store.exclusively {
                                ran = true
                                replace(library)
                            }
                        }
                    delay(200)
                    assertFalse(name, restore.isCompleted)
                    restore.cancelAndJoin()
                }
                assertFalse(name, ran)
                assertArrayEquals(name, before, file.readBytes())
            }
            assertTrue(store.edit(withGoal("After")) is SaveResult.Saved)
        }

    @Test
    fun aWriteStillWaitingWhenItsSessionEndsIsRefused() =
        run {
            val store = store()
            store.load()
            val writing = CountDownLatch(1)
            val go = CountDownLatch(1)
            onWrite = {
                writing.countDown()
                go.await(10, TimeUnit.SECONDS)
            }
            var first: Deferred<SaveResult>? = null
            var late: Deferred<SaveResult>? = null
            store.importing {
                // Holds the writer lock, so the session's own write has to wait for it.
                first = this@run.async(Dispatchers.Default) { store.edit(withGoal("First")) }
                assertTrue(writing.await(10, TimeUnit.SECONDS))
                late = this@run.async(Dispatchers.Default) { edit(withGoal("Late")) }
                delay(200)
            }
            assertFalse(checkNotNull(late).isCompleted)
            go.countDown()
            assertTrue(checkNotNull(first).await() is SaveResult.Saved)
            assertEquals(SaveResult.Failed, checkNotNull(late).await())
            assertEquals("First", store.goal())
        }

    @Test
    fun anImportDoesNotEndWhileItsWriteIsUnderWay() =
        run {
            val store = store()
            store.load()
            val writing = CountDownLatch(1)
            val go = CountDownLatch(1)
            onWrite = {
                writing.countDown()
                go.await(10, TimeUnit.SECONDS)
            }
            var write: Deferred<SaveResult>? = null
            val import =
                async(Dispatchers.Default) {
                    store.importing {
                        write = this@run.async(Dispatchers.Default) { edit(withGoal("Imported")) }
                        assertTrue(writing.await(10, TimeUnit.SECONDS))
                    }
                }
            assertTrue(writing.await(10, TimeUnit.SECONDS))
            delay(200)
            assertFalse(import.isCompleted)
            go.countDown()
            import.await()
            assertTrue(checkNotNull(write).await() is SaveResult.Saved)
            assertEquals("Imported", store.goal())
        }

    @Test
    fun aSessionThatHasEndedWritesNothing() =
        run {
            val store = store()
            val library = store.stored().copy(months = listOf(month(goal = "Late")))
            var imports: ImportSession? = null
            var restore: ExclusiveSession? = null
            var failed: ExclusiveSession? = null
            store.importing { imports = this }
            store.exclusively { restore = this }
            // One that ended because its block threw.
            runCatching {
                store.exclusively<Unit> {
                    failed = this
                    throw IOException("stopped")
                }
            }
            val before = file.readBytes()
            val late = checkNotNull(imports)
            assertEquals(SaveResult.Failed, late.edit(withGoal("Late")))
            for (ended in listOf(checkNotNull(restore), checkNotNull(failed))) {
                assertEquals(SaveResult.Failed, ended.replace(library))
                // Also while a later session of the same kind is open.
                assertEquals(SaveResult.Failed, store.exclusively { ended.replace(library) })
            }
            assertEquals(SaveResult.Failed, store.importing { late.edit(withGoal("Late")) })
            assertArrayEquals(before, file.readBytes())
        }

    @Test
    fun aRestoreDoesNotEndWhileAReplaceStartedInItIsUnderWay() =
        run {
            val store = store()
            val library = store.stored().copy(months = listOf(month(goal = "Restored")))
            val writing = CountDownLatch(1)
            val go = CountDownLatch(1)
            onWrite = {
                writing.countDown()
                go.await(10, TimeUnit.SECONDS)
            }
            var replacing: Deferred<SaveResult>? = null
            val restore =
                async(Dispatchers.Default) {
                    store.exclusively {
                        // Not a child of the block, so the block does not wait for it by itself.
                        replacing = this@run.async(Dispatchers.Default) { replace(library) }
                        assertTrue(writing.await(10, TimeUnit.SECONDS))
                    }
                }
            assertTrue(writing.await(10, TimeUnit.SECONDS))
            delay(200)
            assertFalse(restore.isCompleted)
            go.countDown()
            restore.await()
            assertTrue(checkNotNull(replacing).await() is SaveResult.Saved)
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

    @Test
    fun theStateFollowsWhatIsReadAndCommittedAndNothingElse() =
        run {
            val store = store()
            assertNull(store.state.value)
            val first = store.stored()
            assertEquals(LibraryState.Loaded(first), store.state.value)

            store.edit(withGoal("Run"))
            assertEquals("Run", store.published())
            // Refused, and a write that fails: the state still holds what is in the file.
            store.edit(withGoal("a".repeat(81)))
            assertEquals("Run", store.published())
            onWrite = { throw IOException("full") }
            assertEquals(SaveResult.Failed, store.edit(withGoal("Swim")))
            assertEquals("Run", store.published())
            onWrite = {}

            store.exclusively { replace(first) }
            assertEquals(LibraryState.Loaded(first), store.state.value)

            file.writeText("{")
            assertTrue(store.load() is LibraryState.Rejected)
            assertTrue(store.state.value is LibraryState.Rejected)
        }

    @Test
    fun aReadForASessionOrForCleanUpIsPublishedToo() =
        run {
            val reads =
                mapOf<String, suspend (LibraryStore) -> Unit>(
                    "backup" to { it.backUp {} },
                    "export" to { it.export {} },
                    "import" to { it.importing {} },
                    "clean-up" to { it.cleanUpPhotos() },
                )
            for ((kind, read) in reads) {
                file.delete()
                val store = store()
                store.load()
                file.writeText("{")
                read(store)
                assertEquals(kind, LibraryState.Rejected(LibraryCheck.FIELDS), store.state.value)
            }
        }

    private fun LibraryStore.published(): String? =
        (state.value as LibraryState.Loaded)
            .library.months
            .single()
            .goal
            ?.text
}
