package com.izzatismail.visi.domain.rules

import java.text.BreakIterator
import java.text.Normalizer

/**
 * Cleaning, counting and trimming text (ADR-004). The cases in `shared/fixtures/text` hold both apps to the same
 * results.
 */
object TextRules {
    const val GOAL_LIMIT = 80
    const val HIGHLIGHT_LIMIT = 80
    const val MESSAGE_LIMIT = 80
    const val NOTE_LIMIT = 500

    // The fixed list of spaces, as in shared/fixtures/text/spaces.json: Unicode's White_Space characters.
    private val spaces =
        (
            (0x0009..0x000D) + 0x0020 + 0x0085 + 0x00A0 + 0x1680 + (0x2000..0x200A) +
                0x2028 + 0x2029 + 0x202F + 0x205F + 0x3000
        ).toHashSet()

    private val lineBreak = Regex("\r\n|[\n\u000B\u000C\r\u0085\u2028\u2029]")

    private const val TAB = '\t'.code
    private const val LINE_FEED = '\n'.code

    fun isSpace(codePoint: Int): Boolean = codePoint in spaces

    /** True when [text] is empty or holds only spaces and line breaks. */
    fun isBlank(text: String): Boolean = text.all { isSpace(it.code) }

    /** Each line break or tab becomes one space. */
    fun lineBreaksToSpaces(text: String): String = lineBreak.replace(text, " ").replace('\t', ' ')

    /** A single-line field: a goal, a highlight line or the message to yourself. Ends are not trimmed. */
    fun cleanLine(text: String): String = normalise(lineBreaksToSpaces(text))

    /** A note: line breaks are kept, each as one line feed. Ends are not trimmed. */
    fun cleanNote(text: String): String = normalise(lineBreak.replace(text, "\n").replace('\t', ' '))

    /** A single-line field as it is stored. */
    fun storedLine(text: String): String = trimSpaces(cleanLine(text))

    /** A note as it is stored. */
    fun storedNote(text: String): String = trimSpaces(cleanNote(text))

    /** The length in Unicode code points. A CR LF pair is one line break, so it counts as 1. */
    fun count(text: String): Int {
        var count = text.codePointCount(0, text.length)
        var pair = text.indexOf("\r\n")
        while (pair >= 0) {
            count--
            pair = text.indexOf("\r\n", pair + 2)
        }
        return count
    }

    fun fits(
        text: String,
        limit: Int,
    ): Boolean = count(text) <= limit

    /**
     * The longest start of [text] that fits [limit] and ends between two visible characters: what a paste that is
     * too long keeps. The cut may differ slightly between phones, because the system finds the characters.
     */
    fun cut(
        text: String,
        limit: Int,
    ): String {
        if (fits(text, limit)) return text
        val characters = BreakIterator.getCharacterInstance()
        characters.setText(text)
        var end = 0
        var next = characters.next()
        while (next != BreakIterator.DONE && fits(text.substring(0, next), limit)) {
            end = next
            next = characters.next()
        }
        return text.substring(0, end)
    }

    /** The start of a long note as a highlight line: the most whole words that fit (D42). No "…" is added. */
    fun highlightLine(note: String): String {
        val line = storedLine(note)
        if (fits(line, HIGHLIGHT_LIMIT)) return line
        val codePoints = line.codePoints().toArray()
        // A space at index i leaves i code points before it.
        val lastSpace = (HIGHLIGHT_LIMIT downTo 1).firstOrNull { isSpace(codePoints[it]) }
        return if (lastSpace != null) {
            trimSpaces(String(codePoints, 0, lastSpace))
        } else {
            cut(line, HIGHLIGHT_LIMIT)
        }
    }

    // Every space is one UTF-16 unit.
    private fun trimSpaces(text: String): String = text.trim { isSpace(it.code) }

    // Drops control characters and unpaired surrogates, then composes (NFC). A line feed or tab left here is wanted.
    private fun normalise(text: String): String {
        val kept = StringBuilder(text.length)
        text
            .codePoints()
            .filter { it == LINE_FEED || it == TAB || !(Character.isISOControl(it) || isSurrogate(it)) }
            .forEach { kept.appendCodePoint(it) }
        return Normalizer.normalize(kept, Normalizer.Form.NFC)
    }

    /** True when [text] holds half of a pair. A plain loop: the save-time checks run it over every note (P6). */
    internal fun hasUnpairedSurrogate(text: String): Boolean {
        var index = 0
        while (index < text.length) {
            val unit = text[index++]
            if (unit.isSurrogate()) {
                val paired = unit.isHighSurrogate() && index < text.length && text[index].isLowSurrogate()
                if (!paired) return true
                index++
            }
        }
        return false
    }

    /** True for a surrogate code point, which [String.codePoints] only returns when it has no partner. */
    internal fun isSurrogate(codePoint: Int): Boolean =
        codePoint in Character.MIN_SURROGATE.code..Character.MAX_SURROGATE.code
}
