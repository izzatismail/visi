package com.izzatismail.visi.data.library

import androidx.datastore.core.DataStore
import androidx.datastore.core.DataStoreFactory
import com.izzatismail.visi.domain.model.Library
import com.izzatismail.visi.domain.model.ReminderSettings
import com.izzatismail.visi.domain.model.Settings
import com.izzatismail.visi.domain.repository.Clock
import com.izzatismail.visi.domain.repository.LibraryRepository
import com.izzatismail.visi.domain.repository.LibraryState
import com.izzatismail.visi.domain.repository.SaveResult
import com.izzatismail.visi.domain.rules.LibraryCheck
import com.izzatismail.visi.domain.rules.LibraryChecks
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.async
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import java.io.File
import java.time.LocalTime

/** What a session that holds photo files may do: change the document, through the same writer as everyone. */
fun interface ImportSession {
    suspend fun edit(change: (Library) -> Library): SaveResult
}

/** What a restore or Delete all may do while it holds everything else. */
fun interface ExclusiveSession {
    /** Stores [library] in place of the document, whether or not that one can be read. */
    suspend fun replace(library: Library): SaveResult
}

/**
 * The store of `files/library/` (ADR-003): `library.json` through DataStore, and the photo files beside it.
 * [directory] is that folder; [scope] lives as long as the app, so a save outlives the screen that asked for it.
 *
 * DataStore's own copy is not trusted: it keeps a new value before the file is renamed, so it can hold one that
 * was never stored. Every read here goes to the file: [load], a snapshot and clean-up read it in full, and a save
 * reads every byte of it, skipping only the decoding of bytes already known (see [LibrarySerializer]).
 */
class LibraryStore internal constructor(
    private val directory: File,
    private val scope: CoroutineScope,
    private val clock: Clock,
    private val setupDone: suspend () -> Boolean,
    private val folderSync: FolderSync,
    private val onSavedWithoutSync: () -> Unit,
    private val serializer: LibrarySerializer,
    private val presence: FilePresence = OsFilePresence,
) : LibraryRepository {
    constructor(
        directory: File,
        scope: CoroutineScope,
        clock: Clock,
        setupDone: suspend () -> Boolean,
        folderSync: FolderSync,
        onSavedWithoutSync: () -> Unit,
    ) : this(directory, scope, clock, setupDone, folderSync, onSavedWithoutSync, LibrarySerializer())

    private val file = File(directory, FILE)
    private val photos = File(directory, "photos")

    // DataStore writes here and renames it over the document.
    private val scratch = File(directory, "$FILE.tmp")

    private val gate = LibraryGate()
    private val startMutex = Mutex()
    private var started = false

    // Set only under the writer lock, so it follows the file in order. Never from DataStore.data.
    private val published = MutableStateFlow<LibraryState?>(null)
    override val state: StateFlow<LibraryState?> = published.asStateFlow()

    private val dataStore: DataStore<Library?> =
        DataStoreFactory.create(
            serializer = serializer,
            scope = scope,
            produceFile = { file },
        )

    override suspend fun load(): LibraryState {
        gate.checkOutside()
        return inApp {
            start()
            gate.edit { read() }
        }
    }

    override suspend fun edit(change: (Library) -> Library): SaveResult {
        gate.checkOutside()
        return inApp {
            start()
            gate.edit { save(change) }
        }
    }

    /**
     * Runs a backup with one snapshot of the library. Edits go on meanwhile; photo files stay. A restore or Delete
     * all cancels it. Null, and [block] does not run, when the document cannot be read: nothing is then uploaded.
     */
    suspend fun <T : Any> backUp(block: suspend (Library) -> T): T? {
        gate.checkOutside()
        start()
        return gate.backup { snapshot()?.let { block(it) } }
    }

    /** Like [backUp], for an export, which nothing cancels. */
    suspend fun <T : Any> export(block: suspend (Library) -> T): T? {
        gate.checkOutside()
        start()
        return gate.session { snapshot()?.let { block(it) } }
    }

    /**
     * Runs a photo import, which writes files before the document names them: no clean-up runs meanwhile. Null when
     * the document cannot be read. Change the document with the session, never with [edit].
     */
    suspend fun <T : Any> importing(block: suspend ImportSession.() -> T): T? {
        gate.checkOutside()
        start()
        return gate.session {
            val writes = SessionWrites()
            // Looked at under the writer lock, so a write still waiting for it when the session ends is refused.
            val session = ImportSession { change -> toTheEnd { gate.write { writes.write { save(change) } } } }
            try {
                if (snapshot() == null) null else session.block()
            } finally {
                writes.end()
            }
        }
    }

    /**
     * For a restore or Delete all: stops a running backup, waits for an export or import to end, then holds every
     * other change until [block] is done.
     */
    suspend fun <T> exclusively(block: suspend ExclusiveSession.() -> T): T {
        gate.checkOutside()
        start()
        return gate.exclusive {
            val writes = SessionWrites()
            val session = ExclusiveSession { library -> toTheEnd { writes.write { replace(library) } } }
            try {
                session.block()
            } finally {
                writes.end()
            }
        }
    }

    /**
     * Deletes the photo files the document does not name (ADR-003, rule 6 and P3). Only when there is no session,
     * the document loads, and its folder can be synced now. Returns how many were deleted.
     */
    suspend fun cleanUpPhotos(): Int {
        gate.checkOutside()
        return inApp {
            start()
            gate.cleanUp {
                val library = (read() as? LibraryState.Loaded)?.library
                if (library == null || !folderSync.sync(directory)) {
                    0
                } else {
                    val named = library.months.flatMapTo(HashSet()) { month -> month.photos.map { "${it.file}.jpg" } }
                    photoFiles().orEmpty().count { photoName.matches(it.name) && it.name !in named && it.delete() }
                }
            } ?: 0
        }
    }

    // The writes of one session. Once it has ended it no longer holds what kept everyone else out of its way, so it
    // writes nothing; and it does not end while one of its writes is under way.
    private class SessionWrites {
        private val turn = Mutex()

        @Volatile
        private var ended = false

        suspend fun write(block: suspend () -> SaveResult): SaveResult =
            turn.withLock { if (ended) SaveResult.Failed else block() }

        suspend fun end() {
            ended = true
            withContext(NonCancellable) { turn.withLock {} }
        }
    }

    // On the app's scope, so that a caller who goes away does not stop a write.
    private suspend fun <T> inApp(block: suspend () -> T): T = scope.async { block() }.await()

    // For a write inside a session: the session does not end, even when cancelled, before the write has.
    private suspend fun <T> toTheEnd(block: suspend () -> T): T = withContext(NonCancellable) { inApp(block) }

    // Once, before anything else: removes what an interrupted write left.
    private suspend fun start() =
        startMutex.withLock {
            if (!started) {
                scratch.delete()
                photos.listFiles { _, name -> name.endsWith(".tmp") }?.forEach { it.delete() }
                started = true
            }
        }

    // Null when the folder cannot be looked at or listed, which is not the same as holding no photos. Entries are
    // taken by name: asking each whether it is a file would leave out one that cannot be looked at.
    private fun photoFiles(): List<File>? =
        when (presence.exists(photos)) {
            false -> emptyList()
            true -> photos.listFiles()?.toList()
            null -> null
        }

    private suspend fun snapshot(): Library? = inApp { gate.write { (read() as? LibraryState.Loaded)?.library } }

    // Only under the writer lock, like everything below.
    private suspend fun read(): LibraryState = readFile().also { published.value = it }

    private suspend fun readFile(): LibraryState {
        val existed = presence.exists(file) ?: return LibraryState.ReadFailed
        if (!existed) {
            if (setupDone()) return LibraryState.Missing
            val found = photoFiles() ?: return LibraryState.ReadFailed
            if (found.any { it.name.endsWith(".jpg") }) return LibraryState.Missing
        }
        return try {
            // A change that changes nothing reads the file again and writes only when there is none.
            serializer.newOperation()
            // Only a file seen to be missing becomes an empty library. One that was there and gives nothing is a failure.
            val library = checkNotNull(dataStore.updateData { it ?: if (existed) null else emptyLibrary() })
            if (!existed) syncAfterSave(andParent = true)
            LibraryState.Loaded(library)
        } catch (cancellation: CancellationException) {
            throw cancellation
        } catch (error: Exception) {
            failedState(error)
        } catch (_: OutOfMemoryError) {
            scratch.delete()
            LibraryState.ReadFailed
        }
    }

    private fun failedState(error: Exception): LibraryState {
        scratch.delete()
        val rejection = generateSequence<Throwable>(error) { it.cause }.filterIsInstance<LibraryRejectedException>()
        return rejection.firstOrNull()?.let { LibraryState.Rejected(it.check) } ?: LibraryState.ReadFailed
    }

    private suspend fun save(change: (Library) -> Library): SaveResult {
        // Creates the document at the first start, and refuses to make one up in place of a missing one.
        if (presence.exists(file) != true && read() !is LibraryState.Loaded) return SaveResult.Failed
        serializer.saving = true
        return try {
            commit { current -> change(checkNotNull(current)) }
        } finally {
            serializer.saving = false
        }
    }

    // The old document is not read, so one that is damaged, newer, unreadable or too large is replaced all the same.
    private suspend fun replace(library: Library): SaveResult {
        serializer.replacing = true
        return try {
            commit { library }
        } finally {
            serializer.replacing = false
        }
    }

    private class Refusal(
        val check: LibraryCheck,
    ) : Exception()

    // The checks run here, before every write (ADR-003, rule 7).
    private suspend fun commit(next: (Library?) -> Library): SaveResult =
        try {
            serializer.newOperation()
            val stored =
                dataStore.updateData { current ->
                    val changed = next(current)
                    LibraryChecks.firstFailure(changed)?.let { throw Refusal(it) }
                    LibraryJson.exactForm(changed)
                }
            syncAfterSave(andParent = false)
            published.value = LibraryState.Loaded(checkNotNull(stored))
            SaveResult.Saved(stored)
        } catch (refusal: Refusal) {
            SaveResult.Refused(refusal.check)
        } catch (cancellation: CancellationException) {
            throw cancellation
        } catch (_: Exception) {
            // A full disk, a file that cannot be read or renamed, or a document past the limit.
            scratch.delete()
            SaveResult.Failed
        } catch (_: OutOfMemoryError) {
            scratch.delete()
            SaveResult.Failed
        }

    // The document is already in place, so a failure here does not undo the save (ADR-003, P3 step 5).
    private fun syncAfterSave(andParent: Boolean) {
        val synced = folderSync.sync(directory)
        val parentSynced = !andParent || directory.parentFile?.let(folderSync::sync) != false
        if (!synced || !parentSynced) onSavedWithoutSync()
    }

    // What the app writes at its first start: this year, every reminder on at 8pm, the widget not hidden.
    private fun emptyLibrary(): Library {
        val library =
            Library(
                firstYear = clock.today().year.coerceIn(LibraryChecks.FIRST_YEARS),
                settings = Settings(ReminderSettings(true, true, true, LocalTime.of(20, 0)), widgetHidden = false),
                months = emptyList(),
            )
        // Checked and in exact form, like everything that is written.
        check(LibraryChecks.firstFailure(library) == null)
        return LibraryJson.exactForm(library)
    }

    private companion object {
        const val FILE = "library.json"
        val photoName = Regex("[0-9a-f]{64}[.]jpg")
    }
}
