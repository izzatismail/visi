package com.izzatismail.visi.data.library

import androidx.datastore.core.CorruptionException
import androidx.datastore.core.Serializer
import com.izzatismail.visi.domain.model.Library
import com.izzatismail.visi.domain.rules.LibraryCheck
import java.io.FileInputStream
import java.io.FilterOutputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.security.DigestInputStream
import java.security.DigestOutputStream
import java.security.MessageDigest

/** Why a stored document was not read. It holds nothing of the user's (PRI-3). */
internal class LibraryRejectedException(
    val check: LibraryCheck,
) : Exception(check.code)

/**
 * library.json for DataStore (ADR-003, P1). Null stands for a document that is not there; it is never written.
 *
 * DataStore reads the file again before every write. The serializer remembers the SHA-256 of one document and the
 * library it holds, and hands that library out again when a save reads the very same bytes (DATA-FORMAT.md). It
 * remembers only what it read in full without fault, or wrote itself; every library it is given to write has been
 * checked and is in its exact form.
 *
 * In the first operation of a process DataStore reads the file twice. The second read takes the library the first
 * one decoded, if the bytes are the same, so that a large document is not held twice.
 *
 * [wrapOutput] and [onFullRead] are for tests, which make a write or a read fail and count the full reads.
 */
internal class LibrarySerializer(
    private val maxBytes: Long = StrictJson.MAX_BYTES,
    private val wrapOutput: (OutputStream) -> OutputStream = { it },
    private val onFullRead: () -> Unit = {},
) : Serializer<Library?> {
    override val defaultValue: Library? = null

    private class Remembered(
        val digest: ByteArray,
        val library: Library,
        // The operation that read it in full; null when it was written.
        val readIn: Int?,
    )

    @Volatile
    private var operation = 0

    @Volatile
    private var remembered: Remembered? = null

    /** Set only around the write of a save: the one time a read may be answered from memory. */
    @Volatile
    var saving = false

    /** Set only around a restore or Delete all: the old document is then not read at all. */
    @Volatile
    var replacing = false

    /** Called before each read or write the store asks DataStore for. */
    fun newOperation() {
        operation++
    }

    // The reader goes over the bytes twice. Both times from this one open file, so they are the same bytes.
    // DataStore hands over a FileInputStream; the tests fail if it ever stops doing so.
    override suspend fun readFrom(input: InputStream): Library? {
        // Whatever the old document is, even too large for this phone's memory, it is about to be written over.
        if (replacing) {
            remembered = null
            return null
        }
        val file = (input as FileInputStream).channel
        val known = remembered
        val mayReuse = known != null && (saving || known.readIn == operation)
        if (mayReuse && MessageDigest.isEqual(known.digest, digestOf(input))) return known.library
        onFullRead()
        val digests = mutableListOf<ByteArray>()
        val result =
            LibraryJson.read {
                file.position(0)
                // Closing takes the digest of what was read and leaves DataStore's stream open.
                object : DigestInputStream(input, sha256()) {
                    override fun close() {
                        digests += messageDigest.digest()
                    }
                }
            }
        return when (result) {
            is LibraryRead.Loaded -> {
                // Any doubt that both passes saw the same bytes, and nothing is remembered.
                if (digests.size == 2 && MessageDigest.isEqual(digests[0], digests[1])) {
                    // The same library as before is given out as the same object, so that only one is held.
                    val library = known?.library?.takeIf { it == result.library } ?: result.library
                    remembered = Remembered(digests[0], library, operation)
                    library
                } else {
                    remembered = null
                    result.library
                }
            }

            is LibraryRead.Rejected -> {
                remembered = null
                throw CorruptionException("Rejected", LibraryRejectedException(result.check))
            }
        }
    }

    override suspend fun writeTo(
        t: Library?,
        output: OutputStream,
    ) {
        val library = requireNotNull(t)
        // The digest is of what reaches the file.
        val digest = sha256()
        val capped = CappedOutputStream(wrapOutput(DigestOutputStream(output, digest)), maxBytes)
        val buffered = capped.buffered(BUFFER)
        LibraryJson.write(library, buffered)
        // Not closed: DataStore still has to sync the file.
        buffered.flush()
        // Should the commit still fail, the file keeps other bytes and this is never matched.
        remembered = Remembered(digest.digest(), library, readIn = null)
    }

    private fun sha256() = MessageDigest.getInstance("SHA-256")

    // The whole file, every time: never its size, time or anything else about it.
    private fun digestOf(input: InputStream): ByteArray {
        val digest = sha256()
        val buffer = ByteArray(BUFFER)
        while (true) {
            val read = input.read(buffer)
            if (read < 0) return digest.digest()
            digest.update(buffer, 0, read)
        }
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
