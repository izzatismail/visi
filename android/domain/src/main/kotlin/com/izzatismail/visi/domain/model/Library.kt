package com.izzatismail.visi.domain.model

import java.time.Instant
import java.time.LocalDate
import java.time.LocalTime

// The user's data, as DATA-FORMAT.md describes it. Both apps use these names.
// A model can hold values that break a rule; LibraryChecks says whether it may be stored or restored.
// Goals and notes leave the user's words out of toString, so they cannot reach a log or a crash (PRI-3).

data class Library(
    /** The first year the user can open. */
    val firstYear: Int,
    val settings: Settings,
    /** At most one entry per month, oldest first. */
    val months: List<MonthEntry>,
)

data class Settings(
    val reminders: ReminderSettings,
    val widgetHidden: Boolean,
)

data class ReminderSettings(
    val midMonth: Boolean,
    val monthEnd: Boolean,
    val firstNudge: Boolean,
    /** Hour and minute only. */
    val time: LocalTime,
)

data class MonthEntry(
    val month: CalendarMonth,
    val goal: Goal?,
    val layout: Layout,
    /** In the user's order. */
    val photos: List<Photo>,
    val picks: Picks,
    val notes: List<Note>,
) {
    /** No goal, photo, note or result (REC-15). A result lives inside the goal. Empty months are not stored. */
    val isEmpty: Boolean get() = goal == null && photos.isEmpty() && notes.isEmpty()
}

/** Category and result live inside the goal, so neither can exist without one (MON-14, D50). */
data class Goal(
    val text: String,
    val category: Category?,
    val result: GoalResult?,
) {
    override fun toString(): String = "Goal(category=$category, result=$result)"
}

enum class Category { HEALTH, CAREER, MONEY, FAMILY, LEARNING, TRAVEL, PERSONAL, OTHER }

enum class GoalResult { ACHIEVED, PARTLY, NOT_YET }

/** How a month is shown. [picks] is how many photos the user can pick for it. */
enum class Layout(
    val picks: Int,
) {
    SINGLE(1),
    GRID2(4),
    GRID3(8),
}

data class Photo(
    val id: String,
    /** SHA-256 of the JPEG, 64 hex digits; the file is `photos/<file>.jpg`. */
    val file: String,
    val width: Int,
    val height: Int,
    val crop: Crop,
)

/** Centre point from 0 to 1 and zoom from 1 to 8. */
data class Crop(
    val x: Double,
    val y: Double,
    val zoom: Double,
)

/** The IDs of the photos each layout shows. */
data class Picks(
    val single: String?,
    val grid2: List<String>,
    val grid3: List<String>,
)

data class Note(
    val id: String,
    val date: LocalDate,
    val text: String,
    val created: Instant,
) {
    override fun toString(): String = "Note(date=$date)"
}
