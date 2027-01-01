package com.izzatismail.visi.data.library

import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.Job
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import java.util.concurrent.ConcurrentHashMap

/**
 * The one lock of the library and its photo files (ADR-003, rule 6; ADR-006).
 *
 * - An edit and the photo clean-up write one at a time.
 * - A backup, export or import is a session: edits go on beside it, and clean-up does not run while there is one.
 * - A restore or Delete all is exclusive: it stops a running backup, waits for the other sessions to end, and holds
 *   every new edit, session and clean-up until it is done.
 *
 * Nothing here may be entered again from inside itself; a session writes with [write].
 */
internal class LibraryGate {
    // Held by whoever is let in next: briefly by an edit or a new session, for its whole run by an exclusive one.
    private val admission = Mutex()
    private val writer = Mutex()
    private val sessions = MutableStateFlow(0)
    private val backups = ConcurrentHashMap.newKeySet<Job>()

    suspend fun <T> edit(block: suspend () -> T): T = admission.withLock { write(block) }

    /** A write by a session that is already in. */
    suspend fun <T> write(block: suspend () -> T): T = writer.withLock { block() }

    suspend fun <T> session(block: suspend () -> T): T {
        admission.withLock { sessions.update { it + 1 } }
        try {
            return block()
        } finally {
            sessions.update { it - 1 }
        }
    }

    /** A session that [exclusive] cancels. Its caller then gets a CancellationException. */
    suspend fun <T> backup(block: suspend () -> T): T =
        coroutineScope {
            val run = async(start = CoroutineStart.LAZY) { block() }
            admission.withLock {
                backups.add(run)
                sessions.update { it + 1 }
            }
            try {
                run.await()
            } finally {
                backups.remove(run)
                sessions.update { it - 1 }
            }
        }

    suspend fun <T> exclusive(block: suspend () -> T): T =
        admission.withLock {
            backups.forEach { it.cancel() }
            sessions.first { it == 0 }
            write(block)
        }

    /** Runs [block] only when there is no session. Null when it did not run. */
    suspend fun <T> cleanUp(block: suspend () -> T): T? = edit { if (sessions.value == 0) block() else null }
}
