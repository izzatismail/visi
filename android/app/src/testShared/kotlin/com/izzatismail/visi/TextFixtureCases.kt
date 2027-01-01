package com.izzatismail.visi

import com.izzatismail.visi.domain.rules.TextRules
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.int
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Test

/**
 * `shared/fixtures/text`, which both apps run. Here it runs twice: on the development machine and on a phone,
 * whose system finds the visible characters and composes accents.
 */
abstract class TextFixtureCases {
    /** The bytes of a file, by its path under `shared/fixtures`. */
    protected abstract fun fixture(path: String): ByteArray

    private fun list(
        file: String,
        key: String,
    ) = Json
        .parseToJsonElement(fixture(file).decodeToString())
        .jsonObject
        .getValue(key)
        .jsonArray

    private fun cases(
        file: String,
        key: String = "cases",
    ) = list(file, key).map { it.jsonObject }.also { check(it.isNotEmpty()) }

    private fun JsonObject.text(key: String) = getValue(key).jsonPrimitive.content

    private fun JsonObject.number(key: String) = getValue(key).jsonPrimitive.int

    @Test
    fun theSpacesAreTheFixedList() {
        val expected = list("text/spaces.json", "spaces").map { it.jsonPrimitive.content.toInt(16) }
        assertEquals(expected, (0..Character.MAX_CODE_POINT).filter(TextRules::isSpace))
    }

    @Test
    fun textIsCleanedAsStored() {
        for (case in cases("text/clean.json")) {
            val input = case.text("input")
            val stored =
                when (case.text("kind")) {
                    "line" -> TextRules.storedLine(input)
                    "note" -> TextRules.storedNote(input)
                    else -> error("Unknown kind")
                }
            assertEquals(case.text("name"), case.text("stored"), stored)
            assertEquals(case.text("name"), case.number("count"), TextRules.count(stored))
        }
    }

    @Test
    fun unpairedSurrogatesAreDropped() {
        for (case in cases("text/clean.json", "unpairedSurrogates")) {
            val units = case.getValue("inputUtf16").jsonArray.map { it.jsonPrimitive.int.toChar() }
            assertEquals(case.text("name"), case.text("stored"), TextRules.storedLine(String(units.toCharArray())))
        }
    }

    @Test
    fun textIsCountedAndCutAtTheLimit() {
        for (case in cases("text/limits.json")) {
            val name = case.text("name")
            val text = case.text("text")
            val limit = case.number("limit")
            assertEquals(name, case.number("count"), TextRules.count(text))
            assertEquals(name, case.text("fits").toBoolean(), TextRules.fits(text, limit))
            assertEquals(name, case.text("cut"), TextRules.cut(text, limit))
        }
    }

    @Test
    fun aLongNoteBecomesAHighlightLine() {
        for (case in cases("text/highlight.json")) {
            assertEquals(case.text("name"), case.text("line"), TextRules.highlightLine(case.text("note")))
        }
    }
}
