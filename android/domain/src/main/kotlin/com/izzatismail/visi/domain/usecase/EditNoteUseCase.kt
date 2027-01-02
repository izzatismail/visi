package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.repository.Clock
import com.izzatismail.visi.domain.repository.LibraryRepository
import com.izzatismail.visi.domain.rules.TextRules
import java.time.LocalDate

/** Changes a note's date and text. It keeps its ID and the time it was written. */
class EditNoteUseCase(
    private val repository: LibraryRepository,
    private val emptyMonthLayouts: EmptyMonthLayouts,
    private val clock: Clock,
) {
    suspend operator fun invoke(
        month: CalendarMonth,
        id: String,
        date: LocalDate,
        text: String,
    ): EditResult {
        val stored = TextRules.storedNote(text)
        noteRefusal(month, date, stored, clock.today())?.let { return EditResult.Refused(it) }
        return repository.editMonth(month, emptyMonthLayouts) { entry ->
            if (entry.notes.none { it.id == id }) {
                MonthChange.Refuse(EditRefusal.NOT_FOUND)
            } else {
                val notes = entry.notes.map { if (it.id == id) it.copy(date = date, text = stored) else it }
                MonthChange.To(entry.copy(notes = notes))
            }
        }
    }
}
