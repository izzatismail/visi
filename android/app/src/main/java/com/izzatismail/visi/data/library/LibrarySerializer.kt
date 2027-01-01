package com.izzatismail.visi.data.library

import androidx.datastore.core.CorruptionException
import androidx.datastore.core.Serializer
import com.izzatismail.visi.domain.model.Library
import com.izzatismail.visi.domain.rules.LibraryCheck
import java.io.FileInputStream
import java.io.FilterInputStream
import java.io.FilterOutputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream

/** Why a stored document was not read. It holds nothing of the user's (PRI-3). */
internal class LibraryRejectedException(
    val check: LibraryCheck,
) : Exception(check.code)

/**
 * library.json for DataStore (ADR-003, P1). Null stands for a document that is not there; it is never written.
 * [wrap] is for tests that make a write fail.
 */
internal class LibrarySerializer(
    private val maxBytes: Long = StrictJson.MAX_BYTES,
    private val wrap: (OutputStream) -> OutputStream = { it },
) : Serializer<Library?> {
    override val defaultValue: Library? = null

    // The reader goes over the bytes twice. Both times from this one open file, so they are the same bytes.
    // DataStore hands over a FileInputStream; the tests fail if it ever stops doing so.
    override suspend fun readFrom(input: InputStream): Library {
        val file = (input as FileInputStream).channel
        val result =
            LibraryJson.read {
                file.position(0)
                object : FilterInputStream(input) {
                    override fun close() = Unit
                }
            }
        return when (result) {
            is LibraryRead.Loaded -> result.library
            is LibraryRead.Rejected -> throw CorruptionException("Rejected", LibraryRejectedException(result.check))
        }
    }

    override suspend fun writeTo(
        t: Library?,
        output: OutputStream,
    ) {
        val buffered = CappedOutputStream(wrap(output), maxBytes).buffered(BUFFER)
        LibraryJson.write(requireNotNull(t), buffered)
        // Not closed: DataStore still has to sync the file.
        buffered.flush()
    }

    // Stops the write, and so the commit, once the document passes the limit of the format.
    private class CappedOutputStream(
        output: OutputStream,
        private var left: Long,
    ) : FilterOutputStream(output) {
        override fun write(b: Int) {
            take(1)
            out.write(b)
        }

        override fun write(
            b: ByteArray,
            off: Int,
            len: Int,
        ) {
            take(len)
            out.write(b, off, len)
        }

        private fun take(count: Int) {
            left -= count
            if (left < 0) throw IOException("The library is too large")
        }
    }

    private companion object {
        const val BUFFER = 64 * 1024
    }
}
