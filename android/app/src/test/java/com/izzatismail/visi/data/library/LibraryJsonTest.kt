package com.izzatismail.visi.data.library

import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.model.Crop
import com.izzatismail.visi.domain.model.Goal
import com.izzatismail.visi.domain.model.Layout
import com.izzatismail.visi.domain.model.Library
import com.izzatismail.visi.domain.model.MonthEntry
import com.izzatismail.visi.domain.model.Note
import com.izzatismail.visi.domain.model.Photo
import com.izzatismail.visi.domain.model.Picks
import com.izzatismail.visi.domain.model.ReminderSettings
import com.izzatismail.visi.domain.model.Settings
import com.izzatismail.visi.domain.rules.LibraryCheck
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.io.InputStream
import java.time.Instant
import java.time.LocalDate
import java.time.LocalTime

class LibraryJsonTest {
    private val secret = "Private words"

    private fun library(
        goal: Goal?,
        notes: List<Note> = emptyList(),
        crop: Crop = Crop(0.5, 0.5, 1.0),
    ) = Library(
        firstYear = 2026,
        settings = Settings(ReminderSettings(true, true, true, LocalTime.of(8, 5)), widgetHidden = false),
        months =
            listOf(
                MonthEntry(
                    month = CalendarMonth(2026, 3),
                    goal = goal,
                    layout = Layout.SINGLE,
                    photos = listOf(Photo("p", "a".repeat(64), 2048, 1536, crop)),
                    picks = Picks(null, emptyList(), emptyList()),
                    notes = notes,
                ),
            ),
    )

    private fun written(library: Library): String =
        ByteArrayOutputStream().also { LibraryJson.write(library, it) }.toByteArray().decodeToString()

    @Test
    fun whatIsAbsentIsLeftOutAndEmptyListsAreWritten() {
        val text = written(library(goal = null))
        assertFalse(text.contains("goal"))
        assertFalse(text.contains("null"))
        assertFalse(text.contains("single\":\"p"))
        assertTrue(text.contains(""""picks":{"grid2":[],"grid3":[]},"notes":[]"""))
        assertTrue(text.contains(""""time":"08:05""""))
    }

    @Test
    fun aCropIsWrittenWithFourDecimalsAndATimeInWholeSeconds() {
        val note = Note("n", LocalDate.of(2026, 3, 1), "x", Instant.parse("2026-03-01T01:02:03.999Z"))
        val text = written(library(goal = null, notes = listOf(note), crop = Crop(1.0 / 3, 2.0 / 3, 1.23456)))
        assertTrue(text.contains(""""crop":{"x":0.3333,"y":0.6667,"zoom":1.2346}"""))
        assertTrue(text.contains(""""created":"2026-03-01T01:02:03Z""""))
    }

    @Test
    fun anEmptyMonthIsLeftOut() {
        val library = library(goal = null)
        val empty = library.months.single().copy(month = CalendarMonth(2026, 4), photos = emptyList())
        val text = written(library.copy(months = library.months + empty))
        assertTrue(text.contains("2026-03"))
        assertFalse(text.contains("2026-04"))
    }

    @Test
    fun theDocumentClassesPrintNothingOfTheUsers() {
        val goal = GoalDocument(secret, CategoryName.HEALTH, ResultName.PARTLY)
        val note = NoteDocument("n", "2026-03-01", secret, "2026-03-01T00:00:00Z")
        assertEquals("GoalDocument NoteDocument", "$goal $note")
    }

    @Test
    fun aRejectionHoldsNothingFromTheFile() {
        val broken = written(library(Goal(secret, null, null))).dropLast(1)
        val tooLong = written(library(Goal(secret.repeat(10), null, null)))
        val wrongType = tooLong.replace("\"widgetHidden\":false", "\"widgetHidden\":\"$secret\"")
        for (document in listOf(broken, tooLong, wrongType)) {
            val result = LibraryJson.read { ByteArrayInputStream(document.encodeToByteArray()) }
            assertTrue(result is LibraryRead.Rejected)
            assertFalse(result.toString().contains(secret))
        }
        assertEquals(
            LibraryRead.Rejected(LibraryCheck.GOAL),
            LibraryJson.read { ByteArrayInputStream(tooLong.encodeToByteArray()) },
        )
    }

    @Test
    fun aFileThatCannotBeReadIsNotCalledDamaged() {
        val failing =
            object : InputStream() {
                override fun read(): Int = throw IOException("disk")
            }
        assertThrows(IOException::class.java) { LibraryJson.read { failing } }
    }
}
