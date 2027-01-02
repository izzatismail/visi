package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.repository.Clock
import com.izzatismail.visi.domain.repository.LibraryRepository

/** Deletes a note; one already gone is not an error. The screen asks first (MON-9). */
class DeleteNoteUseCase(
    private val repository: LibraryRepository,
    private val emptyMonthLayouts: EmptyMonthLayouts,
    private val clock: Clock,
) {
    suspend operator fun invoke(
        month: CalendarMonth,
        id: String,
    ): EditResult {
        if (!month.hasStartedBy(clock.today())) return EditResult.Refused(EditRefusal.NOT_STARTED)
        return repository.editMonth(month, emptyMonthLayouts) { entry ->
            MonthChange.To(entry.copy(notes = entry.notes.filter { it.id != id }))
        }
    }
}
