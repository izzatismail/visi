package com.izzatismail.visi.data.library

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
import com.izzatismail.visi.domain.rules.LibraryCheck
import com.izzatismail.visi.domain.rules.LibraryChecks
import kotlinx.serialization.ExperimentalSerializationApi
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.decodeFromStream
import kotlinx.serialization.json.encodeToStream
import java.io.InputStream
import java.io.OutputStream
import java.time.DateTimeException
import java.time.Instant
import java.time.LocalDate
import java.time.LocalTime
import java.time.temporal.ChronoUnit
import java.util.Collections
import java.util.Locale
import kotlin.math.roundToLong

/** What reading a library.json gives. A rejection names the failed check and nothing from the file (PRI-3). */
sealed interface LibraryRead {
    data class Loaded(
        val library: Library,
    ) : LibraryRead

    data class Rejected(
        val check: LibraryCheck,
    ) : LibraryRead
}

/**
 * Reads and writes library.json (DATA-FORMAT.md). It streams, so the document is never one String (ADR-003, P1).
 * [StrictJson] goes first and finds the version header, so a newer format is reported as newer; unknown keys are
 * refused when the rest is read.
 */
@OptIn(ExperimentalSerializationApi::class)
object LibraryJson {
    private const val FORMAT = "visi-library"
    private const val VERSION = 1L

    private val json = Json { explicitNulls = false }

    private val month = Regex("([0-9]{4})-([0-9]{2})")
    private val date = Regex("[0-9]{4}-[0-9]{2}-[0-9]{2}")
    private val created = Regex("[0-9]{4}-[0-9]{2}-[0-9]{2}T([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]Z")
    private val time = Regex("([01][0-9]|2[0-3]):[0-5][0-9]")
    private val wholeNumber = Regex("-?(0|[1-9][0-9]*)")

    /**
     * Reads and checks a document. [open] gives the same bytes from the start and is called twice. A failure to
     * read them throws, and is not a rejection: the document may be fine.
     */
    fun read(open: () -> InputStream): LibraryRead =
        try {
            val header = open().use { StrictJson.check(it) }
            checkHeader(header.format, header.version?.takeIf(wholeNumber::matches)?.toLongOrNull())
            val document = open().use { json.decodeFromStream<LibraryDocument>(it) }
            // Again, on what was decoded.
            checkHeader(document.format, document.version)
            val library = document.toLibrary()
            LibraryChecks.firstFailure(library)?.let(::reject) ?: LibraryRead.Loaded(exactForm(library))
        } catch (failure: StrictJson.Failure) {
            reject(failure.check)
        } catch (rejection: Rejection) {
            reject(rejection.check)
        } catch (_: IllegalArgumentException) {
            // The library's messages quote the file, so the exception goes no further (PRI-3).
            reject(LibraryCheck.FIELDS)
        } catch (_: DateTimeException) {
            reject(LibraryCheck.FIELDS)
        }

    private fun checkHeader(
        format: String?,
        version: Long?,
    ) {
        require(format == FORMAT && version != null && version >= VERSION)
        require(version == VERSION, LibraryCheck.VERSION)
    }

    /** Writes [library] and leaves [output] open. The caller runs the checks first (ADR-003, rule 7). */
    fun write(
        library: Library,
        output: OutputStream,
    ) = json.encodeToStream(library.toDocument(), output)

    private fun reject(check: LibraryCheck) = LibraryRead.Rejected(check)

    private class Rejection(
        val check: LibraryCheck,
    ) : Exception()

    private fun require(
        condition: Boolean,
        check: LibraryCheck = LibraryCheck.FIELDS,
    ) {
        if (!condition) throw Rejection(check)
    }

    // A number too large for the model is a wrong value, not one to cut short.
    private fun Long.toWholeInt(): Int {
        require(this in Int.MIN_VALUE..Int.MAX_VALUE)
        return toInt()
    }

    private fun LibraryDocument.toLibrary() =
        Library(
            firstYear = firstYear.toWholeInt(),
            settings =
                Settings(
                    reminders =
                        with(settings.reminders) {
                            require(LibraryJson.time.matches(time), LibraryCheck.REMINDER_TIME)
                            ReminderSettings(midMonth, monthEnd, firstNudge, LocalTime.parse(time))
                        },
                    widgetHidden = settings.widgetHidden,
                ),
            months = months.map { it.toEntry() },
        )

    private fun MonthDocument.toEntry(): MonthEntry {
        val parts = LibraryJson.month.matchEntire(month)
        require(parts != null)
        val (year, monthOfYear) = parts!!.destructured
        return MonthEntry(
            month = CalendarMonth(year.toInt(), monthOfYear.toInt()),
            goal = goal?.let { Goal(it.text, it.category?.toModel(), it.result?.toModel()) },
            layout = Layout.valueOf(layout.name),
            photos =
                photos.map {
                    Photo(
                        id = it.id,
                        file = it.file,
                        width = it.width.toWholeInt(),
                        height = it.height.toWholeInt(),
                        crop = Crop(it.crop.x, it.crop.y, it.crop.zoom),
                    )
                },
            picks = Picks(picks.single, picks.grid2, picks.grid3),
            notes =
                notes.map {
                    require(date.matches(it.date) && created.matches(it.created))
                    Note(it.id, LocalDate.parse(it.date), it.text, Instant.parse(it.created))
                },
        )
    }

    private fun CategoryName.toModel() = Category.valueOf(name)

    private fun ResultName.toModel() = GoalResult.valueOf(name)

    private fun Library.toDocument() =
        LibraryDocument(
            format = FORMAT,
            version = VERSION,
            firstYear = firstYear.toLong(),
            settings =
                with(settings.reminders) {
                    val clockTime = String.format(Locale.ROOT, "%02d:%02d", time.hour, time.minute)
                    SettingsDocument(
                        RemindersDocument(midMonth, monthEnd, firstNudge, clockTime),
                        settings.widgetHidden,
                    )
                },
            months = months.asStored().map { it.toDocument() },
        )

    private fun MonthEntry.toDocument() =
        MonthDocument(
            month = String.format(Locale.ROOT, "%04d-%02d", month.year, month.month),
            goal =
                goal?.let { goal ->
                    GoalDocument(
                        text = goal.text,
                        category = goal.category?.let { CategoryName.valueOf(it.name) },
                        result = goal.result?.let { ResultName.valueOf(it.name) },
                    )
                },
            layout = LayoutName.valueOf(layout.name),
            photos =
                photos.map {
                    val crop = with(it.crop.rounded()) { CropDocument(x, y, zoom) }
                    PhotoDocument(it.id, it.file, it.width.toLong(), it.height.toLong(), crop)
                },
            picks = PicksDocument(picks.single, picks.grid2, picks.grid3),
            notes =
                notes.map {
                    val moment = it.created.truncatedTo(ChronoUnit.SECONDS).toString()
                    NoteDocument(it.id, it.date.toString(), it.text, moment)
                },
        )

    /**
     * [library] as it reads back after being written: empty months left out, months oldest first, crops with four
     * decimals, times to the minute and moments to the second. Only for a library that passed the checks: they judge
     * a crop before it is rounded.
     *
     * Every list in the result is its own and cannot be changed, so whoever keeps the result can trust it.
     */
    fun exactForm(library: Library): Library {
        val reminders = library.settings.reminders
        return library.copy(
            settings =
                library.settings.copy(
                    reminders = reminders.copy(time = reminders.time.truncatedTo(ChronoUnit.MINUTES)),
                ),
            months =
                library.months
                    .asStored()
                    .map { month ->
                        month.copy(
                            photos = month.photos.map { it.copy(crop = it.crop.rounded()) }.frozen(),
                            picks =
                                month.picks.copy(
                                    grid2 =
                                        month.picks.grid2
                                            .toList()
                                            .frozen(),
                                    grid3 =
                                        month.picks.grid3
                                            .toList()
                                            .frozen(),
                                ),
                            notes = month.notes.map { it.inWholeSeconds() }.frozen(),
                        )
                    }.frozen(),
        )
    }

    private fun <T> List<T>.frozen(): List<T> = Collections.unmodifiableList(this)

    // A month with nothing in it is left out (DATA-FORMAT.md).
    private fun List<MonthEntry>.asStored() =
        filterNot { it.isEmpty }.sortedWith(compareBy({ it.month.year }, { it.month.month }))

    // Not copied when already whole, as nearly every note is.
    private fun Note.inWholeSeconds() =
        if (created.nano == 0) this else copy(created = created.truncatedTo(ChronoUnit.SECONDS))

    // A crop is stored with four decimals.
    private fun Crop.rounded() = Crop(x.rounded(), y.rounded(), zoom.rounded())

    private fun Double.rounded() = (this * 10_000).roundToLong() / 10_000.0
}
