package com.izzatismail.visi

import com.izzatismail.visi.data.library.LibraryJson
import com.izzatismail.visi.data.library.LibraryRead
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream

/**
 * `shared/fixtures/library`, which both apps run: `cases.json` says which check each file fails, if any. An accepted
 * file with `readsAs` is read as that other file, for example with its months sorted.
 */
abstract class LibraryFixtureCases {
    /** The bytes of a file, by its path under `shared/fixtures`. */
    protected abstract fun fixture(path: String): ByteArray

    protected data class Case(
        val file: String,
        val check: String?,
        val problem: String?,
        val readsAs: String?,
    )

    protected fun libraryCases(): List<Case> =
        Json
            .parseToJsonElement(fixture("library/cases.json").decodeToString())
            .jsonObject
            .getValue("cases")
            .jsonArray
            .map { it.jsonObject }
            .map { case ->
                Case(
                    file = case.getValue("file").jsonPrimitive.content,
                    check = case["check"]?.jsonPrimitive?.content,
                    problem = case["problem"]?.jsonPrimitive?.content,
                    readsAs = case["readsAs"]?.jsonPrimitive?.content,
                )
            }

    private fun read(bytes: ByteArray) = LibraryJson.read { ByteArrayInputStream(bytes) }

    @Test
    fun eachFileIsAcceptedOrFailsItsCheck() {
        val cases = libraryCases()
        assertTrue(cases.any { it.check == null } && cases.any { it.check != null })
        for (case in cases) {
            val result = read(fixture("library/${case.file}"))
            val rejected = result as? LibraryRead.Rejected
            assertEquals(case.file, case.check, rejected?.check?.code)
            // NEWER_VERSION is newerVersion in the fixtures.
            val problem =
                rejected?.check?.problem?.name?.lowercase()?.replace(
                    Regex("_([a-z])"),
                ) { it.groupValues[1].uppercase() }
            assertEquals(case.file, case.problem, problem)
        }
    }

    @Test
    fun anAcceptedFileIsTheSameAfterWritingAndReadingAgain() {
        for (case in libraryCases().filter { it.check == null }) {
            val bytes = fixture("library/${case.file}")
            val library = (read(bytes) as LibraryRead.Loaded).library
            val written = ByteArrayOutputStream().also { LibraryJson.write(library, it) }.toByteArray()
            assertEquals(case.file, LibraryRead.Loaded(library), read(written))
            // The same fields and values in the same order, so nothing is added, left out, renamed or moved.
            val expected = case.readsAs?.let { fixture("library/$it") } ?: bytes
            assertEquals(case.file, tree(expected), tree(written))
            assertEquals(case.file, LibraryRead.Loaded(library), read(expected))
        }
    }

    // Numbers are compared by value: a fixture may write 1 where the app writes 1.0.
    private fun tree(bytes: ByteArray): Any = plain(Json.parseToJsonElement(bytes.decodeToString()))

    private fun plain(element: JsonElement): Any =
        when (element) {
            is JsonObject -> {
                element.mapValues { plain(it.value) }
            }

            is JsonArray -> {
                element.map(::plain)
            }

            is JsonPrimitive -> {
                element.content.toDoubleOrNull().takeUnless { element.isString } ?: element.toString()
            }
        }
}
