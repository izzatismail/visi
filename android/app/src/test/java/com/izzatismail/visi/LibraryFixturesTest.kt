package com.izzatismail.visi

import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File

class LibraryFixturesTest : LibraryFixtureCases() {
    private val fixtures = File("../../shared/fixtures")

    override fun fixture(path: String): ByteArray = File(fixtures, path).readBytes()

    @Test
    fun everyLibraryFileIsListed() {
        val folder = File(fixtures, "library")
        val files =
            folder
                .walk()
                .filter { it.isFile && it.name.endsWith(".json") && it.name != "cases.json" }
                .map { it.relativeTo(folder).invariantSeparatorsPath }
        assertEquals(files.sorted().toList(), libraryCases().map { it.file }.sorted())
    }
}
