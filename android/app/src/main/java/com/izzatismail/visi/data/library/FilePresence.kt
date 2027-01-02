package com.izzatismail.visi.data.library

import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import java.io.File

/** Whether a file or folder is there. `File.exists()` is also false when the system cannot tell. */
fun interface FilePresence {
    /** Null when it cannot be told, which is never to be taken for missing. */
    fun exists(file: File): Boolean?
}

object OsFilePresence : FilePresence {
    override fun exists(file: File): Boolean? =
        try {
            Os.stat(file.path)
            true
        } catch (error: ErrnoException) {
            if (error.errno == OsConstants.ENOENT) false else null
        }
}
