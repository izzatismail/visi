package com.izzatismail.visi

import com.izzatismail.visi.data.library.FilePresence
import com.izzatismail.visi.data.library.FolderSync
import com.izzatismail.visi.data.library.LibrarySerializer
import com.izzatismail.visi.data.library.LibraryStore
import com.izzatismail.visi.data.library.StrictJson
import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.model.Category
import com.izzatismail.visi.domain.model.Crop
import com.izzatismail.visi.domain.model.Goal
import com.izzatismail.visi.domain.model.GoalResult
import com.izzatismail.visi.domain.model.Layout
import com.izzatismail.visi.domain.model.Library
import com.izzatismail.visi.domain.model.MonthEntry
import com.izzatismail.visi.domain.model.Photo
import com.izzatismail.visi.domain.model.Picks
import com.izzatismail.visi.domain.repository.Clock
import com.izzatismail.visi.domain.repository.LibraryRepository
import com.izzatismail.visi.domain.repository.LibraryState
import com.izzatismail.visi.domain.repository.SaveResult
import com.izzatismail.visi.domain.usecase.AddNoteUseCase
import com.izzatismail.visi.domain.usecase.DefaultNoteDateUseCase
import com.izzatismail.visi.domain.usecase.DeleteGoalUseCase
import com.izzatismail.visi.domain.usecase.DeleteNoteUseCase
import com.izzatismail.visi.domain.usecase.EditNoteUseCase
import com.izzatismail.visi.domain.usecase.EditRefusal
import com.izzatismail.visi.domain.usecase.EditResult
import com.izzatismail.visi.domain.usecase.EmptyMonthLayouts
import com.izzatismail.visi.domain.usecase.LowerFirstYearUseCase
import com.izzatismail.visi.domain.usecase.MonthState
import com.izzatismail.visi.domain.usecase.ObserveMonthUseCase
import com.izzatismail.visi.domain.usecase.ObserveTodayUseCase
import com.izzatismail.visi.domain.usecase.SaveGoalUseCase
import com.izzatismail.visi.domain.usecase.SetLayoutUseCase
import com.izzatismail.visi.domain.usecase.SetPicksUseCase
import com.izzatismail.visi.domain.usecase.SetResultUseCase
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.cancelAndJoin
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.job
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.time.Duration
import java.time.Instant
import java.time.LocalDate

/** The use cases over the real store, on the development machine and on a phone. */
abstract class UseCaseCases {
    protected abstract val realSync: FolderSync

    protected abstract val realPresence: FilePresence

    @get:Rule
    val folder = TemporaryFolder()

    private var today = LocalDate.of(2026, 3, 12)
    private var now = Instant.parse("2026-03-12T12:00:00Z")

    private val clock =
        object : Clock {
            override fun now(): Instant = now

            override fun today(): LocalDate = today

            override fun untilTomorrow(): Duration = Duration.ofHours(12)
        }

    private val march = CalendarMonth(2026, 3)
    private val april = CalendarMonth(2026, 4)

    private val scopes = mutableListOf<CoroutineScope>()
    private val file by lazy { File(folder.root, "library/library.json") }

    // A new app is a new start: the same files, and nothing in memory.
    private inner class App {
        val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO).also(scopes::add)
        val store =
            LibraryStore(
                directory = File(folder.root, "library"),
                scope = scope,
                clock = clock,
                setupDone = { false },
                folderSync = realSync,
                onSavedWithoutSync = {},
                serializer = LibrarySerializer(StrictJson.MAX_BYTES),
                presence = realPresence,
            )
        val layouts = EmptyMonthLayouts()
        private var ids = 0
        val observeToday = ObserveTodayUseCase(clock)
        val observeMonth = ObserveMonthUseCase(store, observeToday, layouts)
        val saveGoal = SaveGoalUseCase(store, layouts)
        val deleteGoal = DeleteGoalUseCase(store, layouts)
        val setResult = SetResultUseCase(store, layouts, clock)
        val addNote = AddNoteUseCase(store, layouts, clock) { "note-${++ids}" }
        val editNote = EditNoteUseCase(store, layouts, clock)
        val deleteNote = DeleteNoteUseCase(store, layouts, clock)
        val setLayout = SetLayoutUseCase(store, layouts)
        val setPicks = SetPicksUseCase(store, layouts)
        val lowerFirstYear = LowerFirstYearUseCase(store, clock)

        suspend fun library(): Library = (store.load() as LibraryState.Loaded).library

        suspend fun entry(month: CalendarMonth): MonthEntry? = library().months.find { it.month == month }

        suspend fun shown(month: CalendarMonth): MonthState.Loaded {
            store.load()
            return observeMonth(month).first() as MonthState.Loaded
        }
    }

    private var current: App? = null

    private fun app(): App {
        close()
        return App().also { current = it }
    }

    // DataStore allows one instance a file until its scope has ended.
    @After
    fun close() {
        runBlocking { scopes.forEach { it.coroutineContext.job.cancelAndJoin() } }
        scopes.clear()
    }

    private fun run(block: suspend CoroutineScope.() -> Unit) = runBlocking { withTimeout(30_000) { block() } }

    private fun refused(reason: EditRefusal) = EditResult.Refused(reason)

    private fun photos(count: Int) =
        (1..count).map { Photo("p$it", it.toString().repeat(64).take(64), 10, 10, Crop(0.5, 0.5, 1.0)) }

    private suspend fun App.withPhotos(
        month: CalendarMonth,
        count: Int,
    ) = store.edit {
        val entry = MonthEntry(month, null, Layout.SINGLE, photos(count), Picks(null, listOf(), listOf()), listOf())
        it.copy(months = listOf(entry))
    }

    @Test
    fun aGoalIsCleanedAndKeptWithItsCategory() =
        run {
            val app = app()
            // A decomposed "é", a tab, a line break and spaces at both ends.
            assertEquals(EditResult.Saved, app.saveGoal(march, "  Cafe\u0301\tand\r\nrun  ", Category.HEALTH))
            assertEquals(Goal("Caf\u00e9 and run", Category.HEALTH, null), app.entry(march)?.goal)
            assertEquals(EditResult.Saved, app.saveGoal(march, "a".repeat(80), null))
            assertEquals(Goal("a".repeat(80), null, null), app.entry(march)?.goal)
        }

    @Test
    fun aBlankOrTooLongGoalIsRefused() =
        run {
            val app = app()
            app.saveGoal(march, "Run", null)
            val before = app.library()
            assertEquals(refused(EditRefusal.BLANK), app.saveGoal(march, " \n\u3000 ", null))
            assertEquals(refused(EditRefusal.TOO_LONG), app.saveGoal(march, "a".repeat(81), null))
            assertEquals(before, app.library())
        }

    @Test
    fun editingAGoalKeepsItsResultAndDeletingItKeepsNotesAndPhotos() =
        run {
            val app = app()
            app.withPhotos(march, 1)
            app.saveGoal(march, "Run", Category.HEALTH)
            app.addNote(march, today, "Ran")
            assertEquals(EditResult.Saved, app.setResult(march, GoalResult.PARTLY))
            app.saveGoal(march, "Swim", null)
            assertEquals(Goal("Swim", null, GoalResult.PARTLY), app.entry(march)?.goal)

            assertEquals(EditResult.Saved, app.deleteGoal(march))
            val entry = app.entry(march)!!
            assertNull(entry.goal)
            assertEquals(1, entry.photos.size)
            assertEquals(listOf("Ran"), entry.notes.map { it.text })
        }

    @Test
    fun aResultNeedsAGoalAndCanBeCleared() =
        run {
            val app = app()
            assertEquals(refused(EditRefusal.NO_GOAL), app.setResult(march, GoalResult.ACHIEVED))
            assertEquals(EditResult.Saved, app.setResult(march, null))
            app.saveGoal(march, "Run", null)
            app.setResult(march, GoalResult.NOT_YET)
            assertEquals(GoalResult.NOT_YET, app.entry(march)?.goal?.result)
            assertEquals(EditResult.Saved, app.setResult(march, null))
            assertNull(app.entry(march)?.goal?.result)
        }

    @Test
    fun aMonthNotStartedTakesAGoalPhotosAndLayoutButNoNoteOrResult() =
        run {
            val app = app()
            assertFalse(app.shown(april).hasStarted)
            app.withPhotos(april, 1)
            assertEquals(EditResult.Saved, app.saveGoal(april, "Run", null))
            assertEquals(EditResult.Saved, app.setLayout(april, Layout.GRID2))
            assertEquals(EditResult.Saved, app.setPicks(april, Layout.GRID2, listOf("p1")))
            val notStarted = refused(EditRefusal.NOT_STARTED)
            assertEquals(notStarted, app.setResult(april, GoalResult.ACHIEVED))
            assertEquals(notStarted, app.setResult(april, null))
            assertEquals(notStarted, app.addNote(april, LocalDate.of(2026, 4, 1), "Ran"))
            assertEquals(notStarted, app.editNote(april, "note-1", LocalDate.of(2026, 4, 1), "Ran"))
            assertEquals(notStarted, app.deleteNote(april, "note-1"))

            // From the first day of the month.
            today = LocalDate.of(2026, 4, 1)
            assertEquals(EditResult.Saved, app.setResult(april, GoalResult.ACHIEVED))
            assertEquals(EditResult.Saved, app.addNote(april, today, "Ran"))
        }

    @Test
    fun startedIsJudgedByYearBeforeMonth() =
        run {
            val app = app()
            app.library()
            today = LocalDate.of(2027, 1, 1)
            assertEquals(EditResult.Saved, app.addNote(CalendarMonth(2026, 12), LocalDate.of(2026, 12, 31), "Ran"))
            val january = CalendarMonth(2028, 1)
            assertEquals(refused(EditRefusal.NOT_STARTED), app.addNote(january, LocalDate.of(2028, 1, 1), "Ran"))
        }

    @Test
    fun aNoteIsCleanedDatedInItsMonthAndKeepsWhenItWasWritten() =
        run {
            val app = app()
            assertEquals(EditResult.Saved, app.addNote(march, LocalDate.of(2026, 3, 1), " one\r\ntwo\t "))
            val note = app.entry(march)!!.notes.single()
            assertEquals("one\ntwo", note.text)
            assertEquals(now, note.created)

            now = now.plusSeconds(60)
            assertEquals(EditResult.Saved, app.editNote(march, note.id, LocalDate.of(2026, 3, 2), "three"))
            val edited = app.entry(march)!!.notes.single()
            assertEquals(note.copy(date = LocalDate.of(2026, 3, 2), text = "three"), edited)

            val before = app.library()
            val outside = refused(EditRefusal.DATE_OUTSIDE_MONTH)
            assertEquals(outside, app.addNote(march, LocalDate.of(2026, 2, 28), "x"))
            assertEquals(outside, app.editNote(march, note.id, LocalDate.of(2025, 3, 2), "x"))
            assertEquals(refused(EditRefusal.BLANK), app.addNote(march, today, " \n "))
            assertEquals(refused(EditRefusal.BLANK), app.editNote(march, note.id, today, ""))
            assertEquals(refused(EditRefusal.TOO_LONG), app.addNote(march, today, "a".repeat(501)))
            assertEquals(refused(EditRefusal.NOT_FOUND), app.editNote(march, "gone", today, "x"))
            assertEquals(before, app.library())

            assertEquals(EditResult.Saved, app.addNote(march, today, "a\r\n".repeat(249) + "ab"))
        }

    @Test
    fun notesAreShownNewestFirst() =
        run {
            val app = app()
            app.addNote(march, LocalDate.of(2026, 3, 5), "fifth")
            app.addNote(march, LocalDate.of(2026, 3, 9), "ninth, first written")
            app.addNote(march, LocalDate.of(2026, 3, 9), "ninth, same second")
            now = now.plusSeconds(1)
            app.addNote(march, LocalDate.of(2026, 3, 9), "ninth, later")
            app.addNote(march, LocalDate.of(2026, 3, 1), "first")
            assertEquals(
                listOf("ninth, later", "ninth, same second", "ninth, first written", "fifth", "first"),
                app
                    .shown(march)
                    .entry.notes
                    .map { it.text },
            )
        }

    @Test
    fun aNoteDateDefaultsToTodayOnlyInTheCurrentMonth() {
        val defaultNoteDate = DefaultNoteDateUseCase(clock)
        assertEquals(today, defaultNoteDate(march))
        assertNull(defaultNoteDate(CalendarMonth(2026, 2)))
        assertNull(defaultNoteDate(CalendarMonth(2025, 3)))
    }

    @Test
    fun aMonthLeftWithNothingIsNotStored() =
        run {
            val app = app()
            app.saveGoal(march, "Run", null)
            app.addNote(march, today, "Ran")
            val id =
                app
                    .entry(march)!!
                    .notes
                    .single()
                    .id
            app.deleteGoal(march)
            assertEquals(EditResult.Saved, app.deleteNote(march, id))
            assertTrue(app.library().months.isEmpty())
            // Already gone.
            assertEquals(EditResult.Saved, app.deleteNote(march, id))
            assertEquals(EditResult.Saved, app.deleteGoal(march))
            assertTrue(app.library().months.isEmpty())
        }

    @Test
    fun aLayoutOnAnEmptyMonthLastsUntilARestart() =
        run {
            val app = app()
            assertEquals(EditResult.Saved, app.setLayout(march, Layout.GRID3))
            assertEquals(Layout.GRID3, app.shown(march).entry.layout)
            assertTrue(app.library().months.isEmpty())
            assertFalse(file.readText().contains("grid3"))
            assertEquals(Layout.SINGLE, app().shown(march).entry.layout)
        }

    @Test
    fun theChosenLayoutIsStoredWithTheMonthsFirstGoalOrNote() =
        run {
            val app = app()
            app.setLayout(march, Layout.GRID2)
            app.setLayout(CalendarMonth(2026, 2), Layout.GRID3)
            app.saveGoal(march, "Run", null)
            app.addNote(CalendarMonth(2026, 2), LocalDate.of(2026, 2, 1), "Ran")
            val restarted = app()
            assertEquals(Layout.GRID2, restarted.entry(march)?.layout)
            assertEquals(Layout.GRID3, restarted.entry(CalendarMonth(2026, 2))?.layout)
        }

    @Test
    fun aMonthThatEmptiesKeepsItsLayoutUntilARestart() =
        run {
            val app = app()
            app.saveGoal(march, "Run", null)
            app.setLayout(march, Layout.GRID2)
            app.deleteGoal(march)
            assertEquals(Layout.GRID2, app.shown(march).entry.layout)
            // The single layout chosen afterwards is not overridden by the one remembered before.
            app.setLayout(march, Layout.SINGLE)
            app.saveGoal(march, "Swim", null)
            assertEquals(Layout.SINGLE, app.entry(march)?.layout)
        }

    // The delete runs once the save has committed and before the save has returned to its caller.
    @Test
    fun aGoalDeletedRightAfterASaveStillLeavesTheLayout() =
        run {
            val app = app()
            app.setLayout(march, Layout.GRID2)
            var afterCommit: (suspend () -> Unit)? = null
            val repository =
                object : LibraryRepository by app.store {
                    override suspend fun edit(change: (Library) -> Library): SaveResult =
                        app.store.edit(change).also { afterCommit?.invoke() }
                }
            afterCommit = { assertEquals(EditResult.Saved, app.deleteGoal(march)) }
            assertEquals(EditResult.Saved, SaveGoalUseCase(repository, app.layouts)(march, "Run", null))
            assertNull(app.entry(march))
            assertEquals(Layout.GRID2, app.shown(march).entry.layout)
        }

    @Test
    fun monthsStayOldestFirst() =
        run {
            val app = app()
            app.library()
            today = LocalDate.of(2027, 2, 1)
            val months = listOf(CalendarMonth(2027, 1), april, CalendarMonth(2026, 12), march)
            months.forEach { assertEquals(EditResult.Saved, app.saveGoal(it, "Run", null)) }
            assertEquals(
                listOf(march, april, CalendarMonth(2026, 12), CalendarMonth(2027, 1)),
                app.library().months.map { it.month },
            )
        }

    @Test
    fun picksAreThisMonthsPhotosUpToWhatTheLayoutHolds() =
        run {
            val app = app()
            app.withPhotos(march, 9)
            val four = listOf("p4", "p3", "p2", "p1")
            assertEquals(EditResult.Saved, app.setPicks(march, Layout.SINGLE, listOf("p2")))
            assertEquals(EditResult.Saved, app.setPicks(march, Layout.GRID2, four))
            assertEquals(EditResult.Saved, app.setPicks(march, Layout.GRID3, (2..9).map { "p$it" }))
            val picks = app.entry(march)!!.picks
            assertEquals("p2", picks.single)
            assertEquals(four, picks.grid2)
            assertEquals(8, picks.grid3.size)

            val before = app.library()
            val breaks = refused(EditRefusal.BREAKS_RULE)
            assertEquals(breaks, app.setPicks(march, Layout.SINGLE, listOf("p1", "p2")))
            assertEquals(breaks, app.setPicks(march, Layout.GRID2, four + "p5"))
            assertEquals(breaks, app.setPicks(march, Layout.GRID2, listOf("p1", "p1")))
            assertEquals(breaks, app.setPicks(march, Layout.GRID2, listOf("other")))
            assertEquals(breaks, app.setPicks(april, Layout.SINGLE, listOf("p1")))
            assertEquals(before, app.library())

            assertEquals(EditResult.Saved, app.setPicks(march, Layout.SINGLE, emptyList()))
            assertNull(app.entry(march)!!.picks.single)
        }

    @Test
    fun aTenthPhotoIsRefused() =
        run {
            val app = app()
            app.library()
            app.withPhotos(march, 9)
            val before = app.library()
            app.store.edit {
                val entry = it.months.single()
                it.copy(months = listOf(entry.copy(photos = entry.photos + entry.photos.first().copy(id = "p10"))))
            }
            assertEquals(before, app.library())
        }

    @Test
    fun aMonthBeforeTheFirstYearIsRefused() =
        run {
            val app = app()
            val before = app.library()
            val earlier = CalendarMonth(2025, 12)
            assertEquals(refused(EditRefusal.BREAKS_RULE), app.saveGoal(earlier, "Run", null))
            assertEquals(before, app.library())
        }

    @Test
    fun rapidChangesToOneMonthAreAllKept() =
        run {
            val app = app()
            app.library()
            val changes =
                listOf(
                    async { app.saveGoal(march, "Run", null) },
                    async { app.setLayout(march, Layout.GRID2) },
                ) + (1..10).map { async { app.addNote(march, today, "Note $it") } }
            assertTrue(changes.awaitAll().all { it == EditResult.Saved })
            val entry = app.entry(march)!!
            assertEquals("Run", entry.goal?.text)
            assertEquals(Layout.GRID2, entry.layout)
            assertEquals(10, entry.notes.size)
        }

    @Test
    fun aDocumentThatCannotBeReadShowsAsNotLoadedAndTakesNoChange() =
        run {
            val app = app()
            assertEquals(MonthState.Loading, app.observeMonth(march).first())
            file.parentFile!!.mkdirs()
            file.writeText("{")
            app.store.load()
            assertEquals(MonthState.CouldNotLoad, app.observeMonth(march).first())
            assertEquals(EditResult.Failed, app.saveGoal(march, "Run", null))
            assertEquals(EditResult.Failed, app.setLayout(march, Layout.GRID2))
            today = LocalDate.of(2020, 1, 1)
            app.lowerFirstYear()
            assertEquals("{", file.readText())
        }

    @Test
    fun anObservedMonthFollowsSavesAndTheDate() =
        run {
            val app = app()
            app.library()
            val shown = app.observeMonth(april)
            assertFalse((shown.first() as MonthState.Loaded).hasStarted)
            app.saveGoal(april, "Run", null)
            assertEquals("Run", (shown.first() as MonthState.Loaded).entry.goal?.text)
            assertEquals(2026, (shown.first() as MonthState.Loaded).firstYear)
            today = LocalDate.of(2026, 4, 1)
            val following = async { app.observeToday.follow() }
            shown.first { (it as MonthState.Loaded).hasStarted }
            following.cancelAndJoin()
        }

    // The user's decision of 2027-01-02: a clock that was ahead at the first start.
    @Test
    fun aFirstYearAheadOfThePhoneIsLowered() =
        run {
            today = LocalDate.of(2030, 1, 1)
            assertEquals(2030, app().library().firstYear)
            today = LocalDate.of(2026, 3, 12)
            val app = app()
            assertEquals(refused(EditRefusal.BREAKS_RULE), app.saveGoal(march, "Run", null))
            app.lowerFirstYear()
            assertEquals(2026, app.library().firstYear)
            assertEquals(EditResult.Saved, app.saveGoal(march, "Run", null))
        }

    @Test
    fun theFirstYearIsNeverRaised() =
        run {
            val app = app()
            assertEquals(2026, app.library().firstYear)
            today = LocalDate.of(2031, 1, 1)
            app.lowerFirstYear()
            assertEquals(2026, app.library().firstYear)
        }

    // A phone that has lost its clock.
    @Test
    fun aPhoneYearBefore2000LowersNothing() =
        run {
            val app = app()
            app.library()
            val before = file.readText()
            for (year in listOf(1970, 1999)) {
                today = LocalDate.of(year, 12, 31)
                app.lowerFirstYear()
                assertEquals(before, file.readText())
            }
            today = LocalDate.of(2000, 1, 1)
            app.lowerFirstYear()
            assertEquals(2000, app.library().firstYear)
        }

    @Test
    fun loweringTheFirstYearKeepsEverySavedMonth() =
        run {
            val app = app()
            app.library()
            app.store.edit { it.copy(firstYear = 2100) }
            app.saveGoal(CalendarMonth(2250, 1), "Far", null)
            val before = app.library().months
            today = LocalDate.of(2026, 3, 12)
            app.lowerFirstYear()
            val library = app.library()
            // 2250 must stay within 200 years of the first year.
            assertEquals(2050, library.firstYear)
            assertEquals(before, library.months)
            assertNotEquals(2100, library.firstYear)
        }

    @Test
    fun noResultHoldsTheUsersWords() =
        run {
            val app = app()
            val secret = "secret words"
            val results =
                listOf(
                    app.saveGoal(march, secret + "a".repeat(80), null),
                    app.addNote(april, today, secret),
                    app.editNote(march, "gone", today, secret),
                    app.saveGoal(CalendarMonth(2020, 1), secret, null),
                )
            assertTrue(results.none { it == EditResult.Saved })
            assertFalse(results.toString().contains("secret"))
            app.saveGoal(march, secret, null)
            app.addNote(march, today, secret)
            assertFalse(app.shown(march).toString().contains("secret"))
            assertFalse(
                app.store.state.value
                    .toString()
                    .contains("secret"),
            )
        }
}
