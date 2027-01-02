package com.izzatismail.visi.domain.repository

import com.izzatismail.visi.domain.model.Library
import com.izzatismail.visi.domain.rules.LibraryCheck
import kotlinx.coroutines.flow.StateFlow

/** The stored library. Every change goes through one writer that outlives the screen asking for it. */
interface LibraryRepository {
    /**
     * What was last read from the file or committed to it; null before the first read. It never holds a change
     * that was not saved. A refused or failed edit commits nothing, but an edit that finds no file reads first, and
     * what that read finds is published, for example [LibraryState.Missing].
     */
    val state: StateFlow<LibraryState?>

    /** The stored document, read and checked now. At the first start it is created, empty. */
    suspend fun load(): LibraryState

    /**
     * Applies [change] to the latest library and saves it. [change] may run after the caller is gone, and may not
     * call the repository.
     */
    suspend fun edit(change: (Library) -> Library): SaveResult
}

/** What there is to show. Anything but [Loaded] is "couldn't load", which is not the same as no user data. */
sealed interface LibraryState {
    data class Loaded(
        val library: Library,
    ) : LibraryState

    /** There is no document, although setup is done or there are photos. */
    data object Missing : LibraryState

    /** The document is damaged, too large, from a newer version or breaks a rule. */
    data class Rejected(
        val check: LibraryCheck,
    ) : LibraryState

    /** The document could not be read or, at the first start, written. It may be fine. */
    data object ReadFailed : LibraryState
}

sealed interface SaveResult {
    /** The change is committed. [library] is what is now stored. */
    data class Saved(
        val library: Library,
    ) : SaveResult

    /** The changed library breaks a rule. Nothing was written. */
    data class Refused(
        val check: LibraryCheck,
    ) : SaveResult

    /** The document could not be read or written. The stored document is as it was. */
    data object Failed : SaveResult
}
