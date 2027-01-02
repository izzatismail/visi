package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.model.MonthEntry
import com.izzatismail.visi.domain.model.Note
import com.izzatismail.visi.domain.repository.LibraryRepository
import com.izzatismail.visi.domain.repository.LibraryState
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.distinctUntilChanged

/** One month as it is to be shown. */
sealed interface MonthState {
    /** The library has not been read yet. */
    data object Loading : MonthState

    /** "Couldn't load this month" (ADR-003, rule 5). [LoadLibraryUseCase] tries again. */
    data object CouldNotLoad : MonthState

    data class Loaded(
        /** An empty entry when nothing is stored for the month. Its notes are newest first. */
        val entry: MonthEntry,
        /** False for a month that has not started: notes and result are then unavailable (MON-6). */
        val hasStarted: Boolean,
        val firstYear: Int,
    ) : MonthState
}

/** The month, kept up to date with what is saved and with the date. */
class ObserveMonthUseCase(
    private val repository: LibraryRepository,
    private val observeToday: ObserveTodayUseCase,
    private val emptyMonthLayouts: EmptyMonthLayouts,
) {
    operator fun invoke(month: CalendarMonth): Flow<MonthState> =
        combine(repository.state, observeToday(), emptyMonthLayouts.layouts) { state, today, layouts ->
            when (state) {
                null -> {
                    MonthState.Loading
                }

                is LibraryState.Loaded -> {
                    val stored = state.library.months.find { it.month == month }
                    val entry = stored ?: emptyMonth(month, layouts)
                    // By date, then by the time written, newest first; of two alike, the one added later.
                    val notes =
                        entry.notes.asReversed().sortedWith(
                            compareByDescending<Note> { it.date }
                                .thenByDescending { it.created },
                        )
                    MonthState.Loaded(
                        entry = entry.copy(notes = notes),
                        hasStarted = month.hasStartedBy(today),
                        firstYear = state.library.firstYear,
                    )
                }

                LibraryState.Missing, is LibraryState.Rejected, LibraryState.ReadFailed -> {
                    MonthState.CouldNotLoad
                }
            }
        }.distinctUntilChanged()
}
