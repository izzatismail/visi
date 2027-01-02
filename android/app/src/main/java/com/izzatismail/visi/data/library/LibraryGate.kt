package com.izzatismail.visi.data.library

import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.Job
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.async
import kotlinx.coroutines.cancelAndJoin
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import java.util.concurrent.ConcurrentHashMap
import kotlin.coroutines.AbstractCoroutineContextElement
import kotlin.coroutines.CoroutineContext
import kotlin.coroutines.coroutineContext

/**
 * The one lock of the library and its photo files (ADR-003, rule 6; ADR-006).
 *
 * - An edit and the photo clean-up write one at a time.
 * - A backup, export or import is a session: edits go on beside it, and clean-up does not run while there is one.
 * - A restore or Delete all is exclusive: it stops a running backup, waits for the other sessions to end, and holds
 *   every new edit, session and clean-up until it is done.
 *
 * Nothing here may be entered again from inside a session or an exclusive run: that could wait for itself for ever,
 * so it fails at once instead. A session writes with [write]. The mark travels in the coroutine context, also to the
 * coroutines the block starts.
 */
internal class LibraryGate {
    // Held by whoever is let in next: briefly by an edit or a new session, for its whole run by an exclusive one.
    private val admission = Mutex()
    private val writer = Mutex()
    private val sessions = MutableStateFlow(0)
    private val backups = ConcurrentHashMap.newKeySet<Job>()

    // On whatever runs a session or an exclusive block.
    class Inside : AbstractCoroutineContextElement(Key) {
        companion object Key : CoroutineContext.Key<Inside>
    }

    suspend fun checkOutside() {
        check(coroutineContext[Inside] == null) {
            "The library was entered again from inside a backup, export, import, restore or Delete all"
        }
    }

    suspend fun <T> edit(block: suspend () -> T): T {
        checkOutside()
        return admission.withLock { write(block) }
    }

    /** A write by a session that is already in. */
    suspend fun <T> write(block: suspend () -> T): T = writer.withLock { block() }

    suspend fun <T> session(block: suspend () -> T): T {
        checkOutside()
        admission.withLock { sessions.update { it + 1 } }
        try {
            return withContext(Inside()) { block() }
        } finally {
            sessions.update { it - 1 }
        }
    }

    /**
     * A session that [exclusive] cancels. Its caller then gets a CancellationException. The session lasts until the
     * block has ended, also when the block is slow to stop and when it is the caller that is cancelled.
     */
    suspend fun <T> backup(block: suspend () -> T): T {
        checkOutside()
        return coroutineScope {
            val run = async(Inside(), start = CoroutineStart.LAZY) { block() }
            admission.withLock {
                backups.add(run)
                sessions.update { it + 1 }
            }
            try {
                run.await()
            } finally {
                withContext(NonCancellable) { run.cancelAndJoin() }
                backups.remove(run)
                sessions.update { it - 1 }
            }
        }
    }

    suspend fun <T> exclusive(block: suspend () -> T): T {
        checkOutside()
        return admission.withLock {
            backups.forEach { it.cancel() }
            sessions.first { it == 0 }
            write { withContext(Inside()) { block() } }
        }
    }

    /** Runs [block] only when there is no session. Null when it did not run. */
    suspend fun <T> cleanUp(block: suspend () -> T): T? = edit { if (sessions.value == 0) block() else null }
}
