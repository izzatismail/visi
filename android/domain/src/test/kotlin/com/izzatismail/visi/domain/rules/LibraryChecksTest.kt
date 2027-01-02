package com.izzatismail.visi.domain.rules

import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.model.Category
import com.izzatismail.visi.domain.model.Crop
import com.izzatismail.visi.domain.model.Goal
import com.izzatismail.visi.domain.model.GoalResult
import com.izzatismail.visi.domain.model.Layout
import com.izzatismail.visi.domain.model.Library
import com.izzatismail.visi.domain.model.MonthEntry
import com.izzatismail.visi.domain.model.Note
import com.izzatismail.visi.domain.model.Photo
import com.izzatismail.visi.domain.model.Picks
import com.izzatismail.visi.domain.model.ReminderSettings
import com.izzatismail.visi.domain.model.Settings
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.Instant
import java.time.LocalDate
import java.time.LocalTime

// The rules both apps share are tested with shared/fixtures/library; these are the cases JSON cannot hold.
class LibraryChecksTest {
    private val empty =
        MonthEntry(
            month = CalendarMonth(2026, 3),
            goal = null,
            layout = Layout.SINGLE,
            photos = emptyList(),
            picks = Picks(null, emptyList(), emptyList()),
            notes = emptyList(),
        )

    private val photo = Photo("p", "a".repeat(64), 10, 10, Crop(0.5, 0.5, 1.0))

    private fun check(month: MonthEntry): LibraryCheck? {
        val settings = Settings(ReminderSettings(true, true, true, LocalTime.of(20, 0)), widgetHidden = false)
        return LibraryChecks.firstFailure(Library(2026, settings, listOf(month)))
    }

    @Test
    fun aCropThatIsNotAFiniteNumberIsRefused() {
        for (value in listOf(Double.NaN, Double.POSITIVE_INFINITY, Double.NEGATIVE_INFINITY)) {
            for (crop in listOf(Crop(value, 0.5, 1.0), Crop(0.5, value, 1.0), Crop(0.5, 0.5, value))) {
                assertEquals(LibraryCheck.CROP, check(empty.copy(photos = listOf(photo.copy(crop = crop)))))
            }
        }
    }

    @Test
    fun aSaveIsRefusedForWhatAReaderWouldRefuse() {
        assertNull(check(empty.copy(photos = listOf(photo))))
        assertEquals(LibraryCheck.FIELDS, check(empty.copy(photos = listOf(photo.copy(file = "../library")))))
        assertEquals(LibraryCheck.FIELDS, check(empty.copy(goal = Goal("a\uD83D", null, null))))
    }

    @Test
    fun aNoteIsCreatedInTheYears0000To9999() {
        fun checkCreated(moment: String) =
            check(empty.copy(notes = listOf(note("x").copy(created = Instant.parse(moment)))))
        assertNull(checkCreated("0000-01-01T00:00:00Z"))
        assertNull(checkCreated("9999-12-31T23:59:59.999Z"))
        assertEquals(LibraryCheck.NOTES, checkCreated("-0001-12-31T23:59:59Z"))
        assertEquals(LibraryCheck.NOTES, checkCreated("+10000-01-01T00:00:00Z"))
    }

    @Test
    fun aPhotoHasAWidthAndAHeight() {
        for (sized in listOf(photo.copy(width = 0), photo.copy(height = 0), photo.copy(width = -1))) {
            assertEquals(LibraryCheck.PHOTOS, check(empty.copy(photos = listOf(sized))))
        }
        assertNull(check(empty.copy(photos = listOf(photo.copy(width = 1, height = 1)))))
    }

    @Test
    fun halfOfAPairIsRefusedWhereverItStands() {
        for (text in listOf("\uD83D", "\uDC00", "a\uD83Da", "\uDC00\uD83D", "\uD83D\uD83D\uDE00", "a\uDE00")) {
            assertEquals(LibraryCheck.FIELDS, check(empty.copy(notes = listOf(note(text)))))
        }
        assertNull(check(empty.copy(notes = listOf(note("a\uD83D\uDE00\uD83D\uDE00")))))
    }

    @Test
    fun aMonthWithNoGoalPhotoOrNoteIsEmpty() {
        assertTrue(empty.isEmpty)
        assertTrue(empty.copy(layout = Layout.GRID3).isEmpty)
        assertFalse(empty.copy(goal = Goal("Run", null, null)).isEmpty)
        assertFalse(empty.copy(photos = listOf(photo)).isEmpty)
        assertFalse(empty.copy(notes = listOf(note("x"))).isEmpty)
    }

    @Test
    fun aModelPrintsNoneOfTheUsersWords() {
        val month = empty.copy(goal = Goal("Private goal", Category.HEALTH, null), notes = listOf(note("Private note")))
        assertFalse(month.toString().contains("Private"))
        assertEquals("Goal", Goal("Private goal", Category.HEALTH, GoalResult.PARTLY).toString())
    }

    private fun note(text: String) = Note("n", LocalDate.of(2026, 3, 1), text, Instant.EPOCH)
}
