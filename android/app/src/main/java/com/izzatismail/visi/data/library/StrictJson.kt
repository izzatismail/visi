package com.izzatismail.visi.data.library

import com.izzatismail.visi.domain.rules.LibraryCheck
import java.io.InputStream
import kotlin.math.abs

/**
 * The strict check of DATA-FORMAT.md: size, UTF-8, the JSON grammar, nesting depth, repeated keys, unpaired
 * surrogates and numbers out of range. It reads the file as a stream and keeps only the keys of the objects it is
 * inside. It knows nothing of the library's fields, so it says the same about a newer format.
 */
internal object StrictJson {
    const val MAX_BYTES = 32L * 1024 * 1024
    const val MAX_DEPTH = 16

    /** The version header of the outer object. [version] is a number as written; anything else is null. */
    class Header(
        val format: String?,
        val version: String?,
    )

    /** [check] is [LibraryCheck.SIZE] or [LibraryCheck.FIELDS]. */
    class Failure(
        val check: LibraryCheck,
    ) : Exception()

    /** Reads [input] to its end. Leaves it open. */
    fun check(
        input: InputStream,
        maxBytes: Long = MAX_BYTES,
    ): Header = Parser(input, maxBytes).document()

    private const val END = -1
    private const val SMALLEST_NORMAL = java.lang.Double.MIN_NORMAL

    private class Parser(
        private val input: InputStream,
        private val maxBytes: Long,
    ) {
        private val buffer = ByteArray(64 * 1024)
        private var length = 0
        private var position = 0
        private var total = 0L

        // The next byte, not yet consumed.
        private var next = 0

        private val text = StringBuilder()
        private var depth = 0
        private var format: String? = null
        private var version: String? = null

        fun document(): Header {
            advance()
            skipSpace()
            if (next != '{'.code) fail()
            objectValue()
            skipSpace()
            if (next != END) fail()
            return Header(format, version)
        }

        // Size comes before every other rule, so a file that is both too large and broken is too large.
        private fun fail(): Nothing {
            while (total <= maxBytes) {
                val read = input.read(buffer)
                if (read < 0) throw Failure(LibraryCheck.FIELDS)
                total += read
            }
            throw Failure(LibraryCheck.SIZE)
        }

        private fun advance() {
            while (position == length) {
                val read = input.read(buffer)
                if (read < 0) {
                    next = END
                    return
                }
                total += read
                if (total > maxBytes) throw Failure(LibraryCheck.SIZE)
                length = read
                position = 0
            }
            next = buffer[position++].toInt() and 0xFF
        }

        private fun expect(char: Char) {
            if (next != char.code) fail()
            advance()
        }

        private fun skipSpace() {
            while (next == ' '.code || next == '\t'.code || next == '\n'.code || next == '\r'.code) advance()
        }

        private fun value() {
            when (next) {
                '{'.code -> objectValue()
                '['.code -> arrayValue()
                '"'.code -> string(keep = false)
                't'.code -> word("true")
                'f'.code -> word("false")
                'n'.code -> word("null")
                else -> number()
            }
        }

        private fun word(word: String) = word.forEach(::expect)

        private fun objectValue() {
            if (++depth > MAX_DEPTH) fail()
            expect('{')
            skipSpace()
            if (next != '}'.code) {
                val keys = HashSet<String>()
                while (true) {
                    if (next != '"'.code) fail()
                    string(keep = true)
                    val key = text.toString()
                    if (!keys.add(key)) fail()
                    skipSpace()
                    expect(':')
                    skipSpace()
                    if (depth == 1) headerValue(key) else value()
                    skipSpace()
                    if (next != ','.code) break
                    advance()
                    skipSpace()
                }
            }
            expect('}')
            depth--
        }

        private fun headerValue(key: String) {
            when {
                key == "format" && next == '"'.code -> {
                    string(keep = true)
                    format = text.toString()
                }

                key == "version" && (next == '-'.code || isDigit()) -> {
                    number()
                    version = text.toString()
                }

                else -> {
                    value()
                }
            }
        }

        private fun arrayValue() {
            if (++depth > MAX_DEPTH) fail()
            expect('[')
            skipSpace()
            if (next != ']'.code) {
                while (true) {
                    value()
                    skipSpace()
                    if (next != ','.code) break
                    advance()
                    skipSpace()
                }
            }
            expect(']')
            depth--
        }

        // A string from its opening quote. With [keep], its value is left in [text].
        private fun string(keep: Boolean) {
            if (keep) text.setLength(0)
            advance()
            // True after a high surrogate, which only a low surrogate may follow.
            var high = false
            while (next != '"'.code) {
                val unit =
                    when {
                        next < 0x20 -> {
                            fail()
                        }

                        next == '\\'.code -> {
                            escape()
                        }

                        next < 0x80 -> {
                            next.also { advance() }
                        }

                        else -> {
                            if (high) fail()
                            val codePoint = utf8()
                            if (keep) text.appendCodePoint(codePoint)
                            continue
                        }
                    }
                val low = unit in Char.MIN_LOW_SURROGATE.code..Char.MAX_LOW_SURROGATE.code
                if (low != high) fail()
                high = unit in Char.MIN_HIGH_SURROGATE.code..Char.MAX_HIGH_SURROGATE.code
                if (keep) text.append(unit.toChar())
            }
            if (high) fail()
            advance()
        }

        // An escape, from its backslash, as one UTF-16 unit.
        private fun escape(): Int {
            advance()
            val unit =
                when (next) {
                    '"'.code, '\\'.code, '/'.code -> next
                    'b'.code -> '\b'.code
                    'f'.code -> 0x0C
                    'n'.code -> '\n'.code
                    'r'.code -> '\r'.code
                    't'.code -> '\t'.code
                    'u'.code -> return hexUnit()
                    else -> fail()
                }
            advance()
            return unit
        }

        private fun hexUnit(): Int {
            var unit = 0
            repeat(4) {
                advance()
                val digit =
                    when (next) {
                        in '0'.code..'9'.code -> next - '0'.code
                        in 'a'.code..'f'.code -> next - 'a'.code + 10
                        in 'A'.code..'F'.code -> next - 'A'.code + 10
                        else -> fail()
                    }
                unit = unit * 16 + digit
            }
            advance()
            return unit
        }

        // One character of two to four bytes (RFC 3629).
        private fun utf8(): Int {
            val first = next
            val following: Int
            var codePoint: Int
            val smallest: Int
            when (first) {
                in 0xC2..0xDF -> {
                    following = 1
                    codePoint = first and 0x1F
                    smallest = 0x80
                }

                in 0xE0..0xEF -> {
                    following = 2
                    codePoint = first and 0x0F
                    smallest = 0x800
                }

                in 0xF0..0xF4 -> {
                    following = 3
                    codePoint = first and 0x07
                    smallest = 0x10000
                }

                else -> {
                    fail()
                }
            }
            repeat(following) {
                advance()
                if (next == END || next and 0xC0 != 0x80) fail()
                codePoint = codePoint shl 6 or (next and 0x3F)
            }
            advance()
            val surrogate = codePoint in Char.MIN_SURROGATE.code..Char.MAX_SURROGATE.code
            if (codePoint < smallest || codePoint > Character.MAX_CODE_POINT || surrogate) fail()
            return codePoint
        }

        private fun isDigit() = next >= '0'.code && next <= '9'.code

        private fun take() {
            text.append(next.toChar())
            advance()
        }

        private fun digits() {
            if (!isDigit()) fail()
            while (isDigit()) take()
        }

        // Leaves the number as written in [text].
        private fun number() {
            text.setLength(0)
            if (next == '-'.code) take()
            if (next == '0'.code) take() else digits()
            if (next == '.'.code) {
                take()
                digits()
            }
            val exponentAt = text.length
            if (next == 'e'.code || next == 'E'.code) {
                take()
                if (next == '+'.code || next == '-'.code) take()
                digits()
            }
            // Without an exponent, a number this short cannot be out of range.
            if (text.length > exponentAt || text.length > 300) inRange(exponentAt)
        }

        private fun inRange(exponentAt: Int) {
            val value = text.toString().toDouble()
            val hasDigit = (0 until exponentAt).any { text[it] in '1'..'9' }
            if (value.isInfinite() || (hasDigit && abs(value) < SMALLEST_NORMAL)) fail()
        }
    }
}
