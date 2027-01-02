package com.izzatismail.visi

import android.content.Context
import com.izzatismail.visi.data.DeviceClock
import com.izzatismail.visi.data.library.LibraryStore
import com.izzatismail.visi.data.library.OsFolderSync
import com.izzatismail.visi.data.reportSavedWithoutSync
import com.izzatismail.visi.domain.usecase.AddNoteUseCase
import com.izzatismail.visi.domain.usecase.DefaultNoteDateUseCase
import com.izzatismail.visi.domain.usecase.DeleteGoalUseCase
import com.izzatismail.visi.domain.usecase.DeleteNoteUseCase
import com.izzatismail.visi.domain.usecase.EditNoteUseCase
import com.izzatismail.visi.domain.usecase.EmptyMonthLayouts
import com.izzatismail.visi.domain.usecase.GetCurrentMonthUseCase
import com.izzatismail.visi.domain.usecase.LoadLibraryUseCase
import com.izzatismail.visi.domain.usecase.LowerFirstYearUseCase
import com.izzatismail.visi.domain.usecase.ObserveMonthUseCase
import com.izzatismail.visi.domain.usecase.ObserveTodayUseCase
import com.izzatismail.visi.domain.usecase.SaveGoalUseCase
import com.izzatismail.visi.domain.usecase.SetLayoutUseCase
import com.izzatismail.visi.domain.usecase.SetPicksUseCase
import com.izzatismail.visi.domain.usecase.SetResultUseCase
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.launch
import java.io.File

/** Wiring by hand (ADR-002): one container, created at start. */
class AppContainer(
    context: Context,
) {
    private val appScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    val getCurrentMonth = GetCurrentMonthUseCase(DeviceClock)

    val library =
        LibraryStore(
            directory = File(context.filesDir, "library"),
            scope = appScope,
            clock = DeviceClock,
            // Nothing can finish setup yet. The build task that adds setup (B09) has to answer this from its state,
            // or a document missing after setup would be replaced by an empty one.
            setupDone = { false },
            folderSync = OsFolderSync,
            onSavedWithoutSync = ::reportSavedWithoutSync,
        )

    private val emptyMonthLayouts = EmptyMonthLayouts()

    val observeToday = ObserveTodayUseCase(DeviceClock)
    val observeMonth = ObserveMonthUseCase(library, observeToday, emptyMonthLayouts)
    val loadLibrary = LoadLibraryUseCase(library)
    val saveGoal = SaveGoalUseCase(library, emptyMonthLayouts)
    val deleteGoal = DeleteGoalUseCase(library, emptyMonthLayouts)
    val setResult = SetResultUseCase(library, emptyMonthLayouts, DeviceClock)
    val defaultNoteDate = DefaultNoteDateUseCase(DeviceClock)
    val addNote = AddNoteUseCase(library, emptyMonthLayouts, DeviceClock)
    val editNote = EditNoteUseCase(library, emptyMonthLayouts, DeviceClock)
    val deleteNote = DeleteNoteUseCase(library, emptyMonthLayouts, DeviceClock)
    val setLayout = SetLayoutUseCase(library, emptyMonthLayouts)
    val setPicks = SetPicksUseCase(library, emptyMonthLayouts)

    private val lowerFirstYear = LowerFirstYearUseCase(library, DeviceClock)

    private val opening by lazy {
        appScope.launch {
            library.load()
            library.cleanUpPhotos()
        }
    }

    /**
     * Once per process, when an activity opens: writes the first document if there is none, then removes photo files
     * nothing names.
     */
    fun openLibrary() {
        opening
    }

    /**
     * For as long as an activity is on screen, from its opening or return: takes the date again, follows it over
     * midnight, and lowers a first year that lies after the phone's year.
     */
    suspend fun whileVisible() {
        coroutineScope {
            launch { observeToday.follow() }
            // After the opening, so that the document is not read twice at a start.
            opening.join()
            lowerFirstYear()
        }
    }
}
