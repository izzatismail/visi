package com.izzatismail.visi.data.library

import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import java.io.File

/** Asks the system to put a folder's entries, such as a rename, on disk (ADR-003, P3). */
fun interface FolderSync {
    /** False when it failed. */
    fun sync(folder: File): Boolean
}

object OsFolderSync : FolderSync {
    override fun sync(folder: File): Boolean =
        try {
            val descriptor = Os.open(folder.path, OsConstants.O_RDONLY, 0)
            try {
                Os.fsync(descriptor)
            } finally {
                Os.close(descriptor)
            }
            true
        } catch (_: ErrnoException) {
            false
        }
}
