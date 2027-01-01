package com.izzatismail.visi.domain.rules

import com.izzatismail.visi.domain.model.Crop
import com.izzatismail.visi.domain.model.Goal
import com.izzatismail.visi.domain.model.Layout
import com.izzatismail.visi.domain.model.Library
import com.izzatismail.visi.domain.model.MonthEntry
import com.izzatismail.visi.domain.model.Note
import java.time.Instant

/** The message a rejected library leads to (DATA-FORMAT.md, "Checks before any replacement"). */
enum class LibraryProblem { DAMAGED, TOO_LARGE, NEWER_VERSION, RULE_BREAKING }

/**
 * Which check a library failed. It is a fixed value that holds nothing of the user's, so it is safe in an error
 * message (PRI-3). [code] is the name the shared fixtures use.
 */
enum class LibraryCheck(
    val code: String,
    val problem: LibraryProblem,
) {
    FIELDS("fields", LibraryProblem.DAMAGED),
    SIZE("size", LibraryProblem.TOO_LARGE),
    VERSION("version", LibraryProblem.NEWER_VERSION),
    REMINDER_TIME("reminderTime", LibraryProblem.DAMAGED),
    CROP("crop", LibraryProblem.DAMAGED),
    MONTHS("months", LibraryProblem.RULE_BREAKING),
    GOAL("goal", LibraryProblem.RULE_BREAKING),
    PHOTOS("photos", LibraryProblem.RULE_BREAKING),
    PICKS("picks", LibraryProblem.RULE_BREAKING),
    NOTES("notes", LibraryProblem.RULE_BREAKING),
}

/**
 * The document rules, run on a restore and before every save (ADR-003, rule 7). The checks on how the file is
 * written (size, the strict check, version, types, reminder time) belong to the reader; the rules on photo files run
 * on import only.
 */
object LibraryChecks {
    const val MAX_PHOTOS = 9
    val FIRST_YEARS = 2000..2200
    private const val YEARS_AFTER_FIRST = 200

    private val photoFile = Regex("[0-9a-f]{64}")
    private val id = Regex("[A-Za-z0-9-]{1,64}")

    // The years 0000 to 9999, which is what `YYYY` can hold.
    private val firstMoment = Instant.parse("0000-01-01T00:00:00Z")
    private val afterLastMoment = Instant.parse("+10000-01-01T00:00:00Z")

    /** The first check [library] fails, in the order below, or null when it passes them all. */
    fun firstFailure(library: Library): LibraryCheck? {
        val months = library.months
        return when {
            !months.all(::hasValidValues) -> LibraryCheck.FIELDS
            !months.all { month -> month.photos.all { isValid(it.crop) } } -> LibraryCheck.CROP
            !hasValidMonths(library) -> LibraryCheck.MONTHS
            !months.all { it.goal == null || isValid(it.goal) } -> LibraryCheck.GOAL
            !hasValidPhotos(months) -> LibraryCheck.PHOTOS
            !months.all(::hasValidPicks) -> LibraryCheck.PICKS
            !hasValidNotes(months) -> LibraryCheck.NOTES
            else -> null
        }
    }

    // A photo's file name becomes a path, and text with half a character cannot be written as UTF-8.
    private fun hasValidValues(month: MonthEntry): Boolean {
        val ids = month.photos.map { it.id } + month.notes.map { it.id }
        val texts = listOfNotNull(month.goal?.text) + month.notes.map { it.text }
        return month.photos.all { photoFile.matches(it.file) } &&
            ids.all(id::matches) &&
            texts.none { text -> text.codePoints().anyMatch(TextRules::isSurrogate) }
    }

    // Written so that NaN fails.
    private fun isValid(crop: Crop): Boolean = crop.x in 0.0..1.0 && crop.y in 0.0..1.0 && crop.zoom in 1.0..8.0

    private fun hasValidMonths(library: Library): Boolean {
        if (library.firstYear !in FIRST_YEARS) return false
        val years = library.firstYear..library.firstYear + YEARS_AFTER_FIRST
        val months = library.months.map { it.month }
        return months.all { it.year in years } && months.areUnique()
    }

    private fun isValid(goal: Goal): Boolean =
        !TextRules.isBlank(goal.text) &&
            TextRules.fits(goal.text, TextRules.GOAL_LIMIT) &&
            goal.text.none { it.isISOControl() || it == '\u2028' || it == '\u2029' }

    private fun hasValidPhotos(months: List<MonthEntry>): Boolean =
        months.all { month ->
            month.photos.size <= MAX_PHOTOS && month.photos.all { it.width >= 1 && it.height >= 1 }
        } &&
            months.flatMap { month -> month.photos.map { it.id } }.areUnique()

    private fun hasValidPicks(month: MonthEntry): Boolean {
        val ids = month.photos.mapTo(HashSet()) { it.id }

        fun isValid(
            picks: List<String>,
            layout: Layout,
        ): Boolean = picks.size <= layout.picks && picks.areUnique() && ids.containsAll(picks)

        return isValid(listOfNotNull(month.picks.single), Layout.SINGLE) &&
            isValid(month.picks.grid2, Layout.GRID2) &&
            isValid(month.picks.grid3, Layout.GRID3)
    }

    private fun hasValidNotes(months: List<MonthEntry>): Boolean =
        months.all { month -> month.notes.all { isValid(it, month) } } &&
            months.flatMap { month -> month.notes.map { it.id } }.areUnique()

    private fun isValid(
        note: Note,
        month: MonthEntry,
    ): Boolean =
        note.date.year == month.month.year &&
            note.date.monthValue == month.month.month &&
            note.created >= firstMoment &&
            note.created < afterLastMoment &&
            !TextRules.isBlank(note.text) &&
            TextRules.fits(note.text, TextRules.NOTE_LIMIT) &&
            note.text.none { it.isISOControl() && it !in NOTE_LINE_BREAKS }

    private const val NOTE_LINE_BREAKS = "\n\r\u000B\u000C\u0085"

    private fun List<Any>.areUnique(): Boolean = size == toHashSet().size
}
