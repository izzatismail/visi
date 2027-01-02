package com.izzatismail.visi.data.library

import com.izzatismail.visi.domain.rules.LibraryCheck
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test
import java.io.ByteArrayInputStream
import java.io.InputStream
import java.io.SequenceInputStream

/** What is too large, or too awkward, to keep as a file in `shared/fixtures`. */
class StrictJsonTest {
    private fun check(
        text: String,
        maxBytes: Long = StrictJson.MAX_BYTES,
    ) = StrictJson.check(ByteArrayInputStream(text.encodeToByteArray()), maxBytes)

    private fun failure(
        input: InputStream,
        maxBytes: Long,
    ) = assertThrows(StrictJson.Failure::class.java) { StrictJson.check(input, maxBytes) }.check

    // Gives one byte at a time, so every character and escape is split across reads.
    private class OneByte(
        private val inner: InputStream,
    ) : InputStream() {
        override fun read(): Int = inner.read()

        override fun read(
            b: ByteArray,
            off: Int,
            len: Int,
        ): Int = inner.read(b, off, minOf(len, 1))
    }

    private fun padded(bytes: Long): InputStream =
        SequenceInputStream(
            ByteArrayInputStream("{}".encodeToByteArray()),
            object : InputStream() {
                private var left = bytes - 2

                override fun read(): Int = if (left-- > 0) ' '.code else -1
            },
        )

    @Test
    fun aFileAtTheLimitPassesAndOneByteMoreIsTooLarge() {
        assertEquals(33_554_432L, StrictJson.MAX_BYTES)
        StrictJson.check(padded(StrictJson.MAX_BYTES))
        assertEquals(LibraryCheck.SIZE, failure(padded(StrictJson.MAX_BYTES + 1), StrictJson.MAX_BYTES))
        assertEquals(
            LibraryRead.Rejected(LibraryCheck.SIZE),
            LibraryJson.read { padded(StrictJson.MAX_BYTES + 1) },
        )
    }

    @Test
    fun aFileThatIsTooLargeAndBrokenIsTooLarge() {
        val broken = "{,}".padEnd(200_000)
        assertEquals(LibraryCheck.SIZE, failure(ByteArrayInputStream(broken.encodeToByteArray()), 100_000))
        assertEquals(LibraryCheck.FIELDS, failure(ByteArrayInputStream(broken.encodeToByteArray()), 200_000))
    }

    @Test
    fun theHeaderIsFoundWhereverItIsAndOnlyInTheOuterObject() {
        val header = check("""{"a":{"version":9,"format":"x"},"vers\u0069on":2,"format":"visi-library"}""")
        assertEquals("visi-library", header.format)
        assertEquals("2", header.version)
        assertEquals(null, check("""{"version":"2"}""").version)
    }

    @Test
    fun charactersSplitAcrossReadsAreRead() {
        val text = """{"format":"é € \ud83c\udfc3 🏃","version":1}"""
        val header = StrictJson.check(OneByte(ByteArrayInputStream(text.encodeToByteArray())))
        assertEquals("é € 🏃 🏃", header.format)
    }

    @Test
    fun whatIsNotOneObjectIsRefused() {
        for (text in listOf("", "  ", "[]", "1", "\"a\"", "null", "{", "{}{}", "{\"a\":1", "{\"a\"}", "{a:1}")) {
            val input = ByteArrayInputStream(text.encodeToByteArray())
            assertEquals(text, LibraryCheck.FIELDS, failure(input, StrictJson.MAX_BYTES))
        }
    }
}
